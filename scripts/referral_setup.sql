-- ==============================================================================
-- MUKHLISS - PROGRAMME DE PARRAINAGE
-- Script de création de la table et du système anti-fraude
-- ==============================================================================

-- 1. Ajout du device_id dans la table clients (Anti-fraude)
ALTER TABLE clients ADD COLUMN IF NOT EXISTS device_id TEXT;

-- 2. Création de la table des parrainages
CREATE TABLE IF NOT EXISTS store_referrals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    referrer_id UUID REFERENCES clients(id) NOT NULL, -- Celui qui invite
    referred_id UUID REFERENCES clients(id) NOT NULL, -- Le nouvel ami
    store_id UUID REFERENCES magasins(id) NOT NULL,   -- Le magasin concerné
    device_id TEXT NOT NULL,                          -- L'ID du téléphone de l'ami
    status TEXT DEFAULT 'pending',                    -- 'pending' (en attente du 1er achat), 'rewarded' (validé)
    created_at TIMESTAMPTZ DEFAULT NOW(),
    rewarded_at TIMESTAMPTZ,
    UNIQUE(referred_id)                               -- Un ami ne peut être parrainé qu'une seule fois
);

-- RLS (Row Level Security) pour store_referrals
ALTER TABLE store_referrals ENABLE ROW LEVEL SECURITY;

-- Les clients peuvent voir leurs propres parrainages (ceux qu'ils ont fait ou reçus)
CREATE POLICY "Clients can view their own referrals" 
ON store_referrals FOR SELECT 
USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

-- Les clients peuvent insérer un parrainage s'ils sont le filleul (lors de l'inscription)
CREATE POLICY "Clients can insert their own referral" 
ON store_referrals FOR INSERT 
WITH CHECK (auth.uid() = referred_id);

-- ==============================================================================
-- 3. TRIGGER AUTOMATIQUE : Validation du parrainage au premier achat
-- ==============================================================================
-- Quand un magasin donne des points à un client pour la 1ère fois, 
-- ce trigger vérifie si le client avait un parrain. Si oui, il donne 50 pts aux deux !

CREATE OR REPLACE FUNCTION check_and_reward_referral()
RETURNS TRIGGER AS $$
DECLARE
    referral_record RECORD;
    reward_points INT := 50; -- Nombre de points offerts pour le parrainage
BEGIN
    -- Chercher si le client qui reçoit les points a un parrainage 'pending' pour CE magasin
    SELECT * INTO referral_record 
    FROM store_referrals 
    WHERE referred_id = NEW.client_id 
      AND store_id = NEW.magasin_id 
      AND status = 'pending'
    LIMIT 1;

    -- Si on a trouvé un parrainage en attente
    IF FOUND THEN
        -- 1. Marquer le parrainage comme 'rewarded'
        UPDATE store_referrals 
        SET status = 'rewarded', rewarded_at = NOW() 
        WHERE id = referral_record.id;

        -- 2. Donner les points au Parrain (referrer_id)
        -- Vérifier si le parrain a déjà un compte point pour ce magasin
        IF EXISTS (SELECT 1 FROM client_magasin_points WHERE client_id = referral_record.referrer_id AND magasin_id = NEW.magasin_id) THEN
            UPDATE client_magasin_points 
            SET points = points + reward_points, updated_at = NOW()
            WHERE client_id = referral_record.referrer_id AND magasin_id = NEW.magasin_id;
        ELSE
            INSERT INTO client_magasin_points (client_id, magasin_id, points)
            VALUES (referral_record.referrer_id, NEW.magasin_id, reward_points);
        END IF;

        -- 3. Donner les points au Filleul (referred_id) en plus de son achat
        NEW.points := NEW.points + reward_points;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Attacher le trigger à la table client_magasin_points
DROP TRIGGER IF EXISTS trigger_reward_referral ON client_magasin_points;
CREATE TRIGGER trigger_reward_referral
BEFORE INSERT OR UPDATE ON client_magasin_points
FOR EACH ROW
EXECUTE FUNCTION check_and_reward_referral();

-- ==============================================================================
-- MUKHLISS - ONESIGNAL INTEGRATION
-- Script pour ajouter la date de naissance au profil client
-- ==============================================================================

-- 1. Ajouter la colonne 'birthdate' (si elle n'existe pas déjà)
ALTER TABLE public.client 
ADD COLUMN IF NOT EXISTS birthdate DATE;

-- 2. Ajouter un commentaire pour la documentation
COMMENT ON COLUMN public.client.birthdate IS 'Date de naissance du client (pour les campagnes anniversaire OneSignal)';

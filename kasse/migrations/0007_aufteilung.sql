-- Aufteilung einer Ausgabe: half = halbe halbe (Standard), M = nur für Milena, J = nur für Jan
ALTER TABLE entries ADD COLUMN split TEXT NOT NULL DEFAULT 'half' CHECK (split IN ('half', 'J', 'M'));

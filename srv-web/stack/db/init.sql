CREATE TABLE IF NOT EXISTS cours (
  id SERIAL PRIMARY KEY,
  titre TEXT NOT NULL,
  niveau TEXT NOT NULL
);

INSERT INTO cours (titre, niveau) VALUES
  ('Introduction aux réseaux', 'Débutant'),
  ('Administration Linux', 'Intermédiaire'),
  ('Sécurité des infrastructures', 'Avancé');

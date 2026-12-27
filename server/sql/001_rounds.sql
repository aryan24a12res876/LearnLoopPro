CREATE TABLE IF NOT EXISTS loop_rounds (
  room varchar(10) NOT NULL,
  token varchar(40) NOT NULL,
  start_id smallint NOT NULL,
  first_code varchar(12) NOT NULL,
  confident boolean NOT NULL,
  follow_code varchar(12) NOT NULL,
  finished_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(room,token)
)

{ pkgs, ... }:
let
  databaseName = "prediction_pies";
in
{
  languages.rust.enable = true;

  packages = with pkgs; [
    sqlx-cli
  ];

  env.DATABASE_URL = "postgresql:///${databaseName}";

  services.postgres = {
    enable = true;
    initialDatabases = [{ name = databaseName; }];
  };
}

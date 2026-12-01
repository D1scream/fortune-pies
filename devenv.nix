{ pkgs, ... }:
let
  databaseName = "prediction_pies";
in
{
  languages.rust.enable = true;

  packages = with pkgs; [
    direnv
    sqlx-cli
    xh
  ];

  env = {
    APP_ADDR = "127.0.0.1:3000";
    DATABASE_URL = "postgresql:///${databaseName}";
  };

  services.postgres = {
    enable = true;
    initialDatabases = [{ name = databaseName; }];
  };
}

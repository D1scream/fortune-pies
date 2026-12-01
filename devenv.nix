{ config, lib, pkgs, ... }:
let
  databaseName = "prediction_pies";
  localRole = "pies_local";
  apiPort = toString config.processes.api.ports.http.value;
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
    PGDATABASE = databaseName;
    DATABASE_URL = "postgresql://${localRole}@127.0.0.1:${toString config.env.PGPORT}/${databaseName}";
  };

  services.postgres = {
    enable = true;
    listen_addresses = "127.0.0.1";
    port = 5432;
    initialDatabases = [{ name = databaseName; user = localRole; }];
    hbaConf = ''
      local all all peer
      host  ${databaseName} ${localRole} 127.0.0.1/32 trust
    '';
  };

  processes.api = {
    exec = "exec env PORT=${apiPort} cargo run --locked";
    ports.http.allocate = 3000;
  };
}

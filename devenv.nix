{ config, lib, pkgs, ... }:
let
  root = lib.escapeShellArg config.devenv.root;
  instanceId = builtins.substring 0 12 (builtins.hashString "sha256" config.devenv.root);
  apiHostname = "api.fortune-pies-${instanceId}.localhost";
  apiPort = toString config.processes.api.ports.http.value;
  databaseName = "prediction_pies";
  localRole = "pies_local";
in
{
  languages.rust.enable = true;

  packages = with pkgs; [
    convco
    direnv
    gnupg
    mdformat
    prek
    shellcheck
    shfmt
    sqlx-cli
    xh
    zstd
  ];

  env = {
    APP_ADDR = "127.0.0.1:3000";
    API_URL = "http://${apiHostname}";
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

  tasks."app:migrate" = {
    exec = "sqlx migrate run";
    after = [ "devenv:processes:postgres@ready" ];
  };

  process.proxy.enable = true;
  processes.api = {
    exec = "exec env PORT=${apiPort} cargo run --locked";
    after = [ "app:migrate" ];
    ports.http.allocate = 3000;
    proxy.hostname = apiHostname;
  };

  scripts.fmt.exec = "exec bash ${root}/scripts/quality.sh fmt";
  scripts.chk.exec = "exec bash ${root}/scripts/quality.sh chk";
}

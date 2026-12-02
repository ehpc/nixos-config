{ ... }:
{
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };
  services.avahi.settings.publish = {
    "disable-publishing" = false;
    disable-user-service-publishing = false;
    publish-addresses = true;
  };
}

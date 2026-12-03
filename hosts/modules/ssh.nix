{ ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    matchBlocks = {
      eagleprod = {
        hostname = "5.78.153.250";
        user = "eagle";
      };
    };
  };
}

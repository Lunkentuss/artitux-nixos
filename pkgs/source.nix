# Single place to bump the upstream release.
{ fetchFromGitHub }:
rec {
  version = "1.1.8";
  src = fetchFromGitHub {
    owner = "Lumice";
    repo = "artitux";
    rev = "v${version}";
    hash = "sha256-dAe6YfMI2XALBfKKoHNJdIKrF53AP8jmwNnOqyG3SnE=";
  };
}

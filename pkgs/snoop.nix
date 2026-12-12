{ python3Packages, fetchFromGitHub }:

python3Packages.buildPythonApplication {
  pname = "snoop-osint";
  version = "2.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "whoamitang";
    repo = "snoop";
    rev = "67aeffa8a4f4d4c0fcfbb43c5d18b9355331d469";
    hash = "sha256-5KukutCqODP7RRH3KBJdX411ELLffkb/P2nKCGejxTo=";
  };

  build-system = with python3Packages; [ setuptools wheel ];

  dependencies = with python3Packages; [
    aiohttp
    beautifulsoup4
    lxml
    rich
    python-dotenv
  ];

  doCheck = false;

  meta.mainProgram = "snoop";
}

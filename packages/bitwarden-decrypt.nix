# tool to decrypt Bitwarden exports
{ stdenvNoCC, python3, fetchFromGitHub }:

let
	python = python3.withPackages (pkgs: [ pkgs.cryptography pkgs.argon2-cffi ]);

in stdenvNoCC.mkDerivation {
	pname = "bitwarden-decrypt";
	version = "1.6-unstable-2026-11-18";

	src = fetchFromGitHub {
		owner = "GurpreetKang";
		repo = "BitwardenDecrypt";
		rev = "313e5abffe99ee72e8ccbd0469e815138974c010";
		hash = "sha256-NpwQtm+JuEknL5JqEmeVnVB7FtWxOleaXGdsvwl+HxQ=";
	};

	installPhase = ''
		mkdir -p $out/share $out/bin
		cp *.py $out/share
		cat <<- EOF > $out/bin/bitwarden-decrypt
			#!/bin/sh
			exec ${python}/bin/python $out/share/BitwardenDecrypt.py "\$@"
		EOF
		chmod a+x $out/bin/bitwarden-decrypt
	'';

	passthru.updateScript = "nixUpdate --version branch";
}

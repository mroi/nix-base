# command line restore utility for the Arq backup tool
{ stdenv, fetchFromGitHub, fetchpatch, xcbuildHook, darwin, zlib }:

stdenv.mkDerivation {
	pname = "arq-restore";
	version = "5.7-unstable-2026-11-12";

	src = fetchFromGitHub {
		owner = "arqbackup";
		repo = "arq_restore";
		rev = "e05e36edf5ad1cc0f0f00d0a10a237d86de61eda";
		hash = "sha256-GQymZyZ8t3UTrJ9oQwb/P02PnOa/ZtXoIJTRuyzfLX0=";
	};
	patches = fetchpatch {
		url = "https://github.com/arqbackup/arq_restore/pull/52.diff";
		hash = "sha256-kaJe1DS+Nuje9yqnsUD0B76KNAI02Y7G3M+SPY8+TVs=";
	};

	nativeBuildInputs = [ xcbuildHook ];
	buildInputs = [ darwin.ICU zlib ];
	xcbuildFlags = "GCC_TREAT_WARNINGS_AS_ERRORS=NO";

	installPhase = ''
		mkdir -p $out/bin
		cp Products/Release/arq_restore $out/bin
	'';

	passthru.updateScript = "nixUpdate --version branch";
}

# custom derivation to reduce trust in Nixpkgs for my standard shell by enforcing oversight
# in addition, use XDG_STATE_DIR for fish state files and generated completions
{ lib, path, stdenv, rustPlatform,
	buildPackages, cargo, cmake, coreutils, darwin, fetchFromGitHub, fetchpatch, fish,
	fishPlugins, gawk, getent, gettext, glibcLocales, gnugrep, gnused, libiconv,
	man-db, ncurses, ninja, nixosTests, nix-update-script, pcre2, pkg-config,
	procps, python3, runCommand, rustc, versionCheckHook, writableTmpDirAsHomeHook,
	writeText
}:

let
	fish = import "${path}/pkgs/by-name/fi/fish/package.nix" {
		# will cause errors if derivation inputs change
		inherit buildPackages cargo cmake coreutils darwin fetchpatch fish fishPlugins
			gawk getent gettext glibcLocales gnugrep gnused lib libiconv man-db
			ncurses ninja nixosTests nix-update-script pcre2 pkg-config procps python3
			runCommand rustc versionCheckHook writableTmpDirAsHomeHook writeText;
		# passthrough functions for argument inspection
		stdenv = stdenv // { mkDerivation = x: lib.fix x; };
		fetchFromGitHub = x: (fetchFromGitHub x) // x;
		rustPlatform = rustPlatform // { fetchCargoVendor = x: (rustPlatform.fetchCargoVendor x) // x; };
	};
	expect = { expected, actual, message, fixup ? null }: let
		printFixup = builtins.trace ("<fixup>" + fixup + "</fixup>");
		wrapper = if fixup != null then printFixup else lib.id;
		error = "fish " + message + ": " + toString actual;
	in if actual == expected then actual else wrapper throw error;

in stdenv.mkDerivation {
	pname = fish.pname;
	version = fish.version;
	src = fetchFromGitHub {
		owner = expect {
			expected = "fish-shell";
			actual = fish.src.owner;
			message = "source owner changed";
		};
		repo = expect {
			expected = "fish-shell";
			actual = fish.src.repo;
			message = "source repo changed";
		};
		tag = fish.version;
		hash = expect {
			expected = "sha256-/q+w18Akm1VUAI1bM1lHud8QPNkpz2xCUh/7+ot44Gk=";
			actual = fish.src.hash;
			message = "source sha256 changed";
			fixup = ''
				curl --silent --location https://github.com/${fish.src.owner}/${fish.src.repo}/archive/refs/tags/${fish.src.tag}.tar.gz | tar x
				hash=$(nix hash path ${fish.src.repo}-${fish.src.tag})
				if test "$hash" = ${fish.src.hash} ; then updateHash hash "$hash" ; fi
				rm -rf ${fish.src.repo}-${fish.src.tag}
			'';
		};
	};
	cargoDeps = rustPlatform.fetchCargoVendor {
		inherit (fish) src;
		hash = expect {
			expected = "sha256-vINXoQKol3rY2WDlU01eLzuzxnTx2w3tAfKSg7tRSGI=";
			actual = fish.cargoDeps.hash;
			message = "cargo deps hash changed";
			fixup = ''
				# TODO: find a way to verify the cargo dependencies
				updateHash cargoDeps ${fish.cargoDeps.hash}
			'';
		};
	};
	outputs = expect {
		expected = [ "out" "doc" ];
		actual = fish.outputs;
		message = "outputs changed";
	};

	nativeBuildInputs = expect {
		expected = [ cargo cmake gettext ninja pkg-config rustc rustPlatform.cargoSetupHook (python3.withPackages (p: [ p.pexpect p.sphinx ])) writableTmpDirAsHomeHook ];
		actual = fish.nativeBuildInputs;
		message = "nativeBuildInputs changed";
	};
	buildInputs = expect {
		expected = [ libiconv pcre2 ];
		actual = fish.buildInputs;
		message = "buildInputs changed";
	};
	propagatedBuildInputs = expect {
		expected = [ coreutils gnugrep gnused gettext ] ++ lib.optional (!stdenv.hostPlatform.isDarwin) man-db;
		actual = fish.propagatedBuildInputs;
		message = "propagatedBuildInputs changed";
	};

	patches = assert fish.version == "4.9.3"; [(writeText "fish-fix-xdg.patch" ''
		--- a/src/path.rs	2026-07-24 20:47:25
		+++ b/src/path.rs	2026-07-24 20:52:09
		@@ -70,7 +70,7 @@
		             &*DATA_DIRECTORY,
		             L!("data"),
		             wgettext!("can not save history"),
		-            L!("XDG_DATA_HOME"),
		+            L!("XDG_STATE_HOME"),
		         ),
		         (
		             &*CONFIG_DIRECTORY,
		@@ -740,10 +740,10 @@
		 }
		 
		 static DATA_DIRECTORY: LazyLock<BaseDirectory> =
		-    LazyLock::new(|| make_base_directory(L!("XDG_DATA_HOME"), L!("/.local/share/fish")));
		+    LazyLock::new(|| make_base_directory(L!("XDG_STATE_HOME"), L!("/.local/state/fish")));
		 
		 static CACHE_DIRECTORY: LazyLock<BaseDirectory> =
		-    LazyLock::new(|| make_base_directory(L!("XDG_CACHE_HOME"), L!("/.cache/fish")));
		+    LazyLock::new(|| make_base_directory(L!("XDG_STATE_HOME"), L!("/.local/state/fish")));
		 
		 static CONFIG_DIRECTORY: LazyLock<BaseDirectory> = LazyLock::new(|| {
		     let config_dir = make_base_directory(L!("XDG_CONFIG_HOME"), L!("/.config/fish"));
		--- a/share/tools/create_manpage_completions.py	2026-07-24 20:52:19
		+++ b/share/tools/create_manpage_completions.py	2026-07-24 20:53:10
		@@ -2225,11 +2225,11 @@
		         sys.exit(0)
		 
		     if not args.stdout and not args.directory:
		-        # Default to ~/.cache/fish/generated_completions
		+        # Default to ~/.local/state/fish/generated_completions
		         # Create it if it doesn't exist
		-        xdg_cache_home = os.getenv("XDG_CACHE_HOME", "~/.cache")
		+        xdg_state_home = os.getenv("XDG_STATE_HOME", "~/.local/state")
		         args.directory = os.path.expanduser(
		-            xdg_cache_home + "/fish/generated_completions/"
		+            xdg_state_home + "/fish/generated_completions/"
		         )
		     if not args.stdout:
		         try:
	'') (fetchpatch {
		url = "https://github.com/fish-shell/fish-shell/commit/95dccbe55eefe73e526563296beded4a8407b8a8.diff";
		hash = "sha256-iJPTdruRzoq222ILFqhftlQLjgmMP891ys6exiYX/qc=";
	})];

	preConfigure = expect {
		expected = "patchShebangs ./build_tools/git_version_gen.sh\npatchShebangs ./tests/test_driver.py\n";
		actual = fish.preConfigure;
		message = "preConfigure changed";
	};
	cmakeFlags = expect {
		expected = [
			"-DCMAKE_INSTALL_DOCDIR:STRING=${placeholder "doc"}/share/doc/fish"
			"-DRust_CARGO_TARGET:STRING=${stdenv.hostPlatform.rust.rustcTarget}"
		] ++ lib.optionals stdenv.hostPlatform.isDarwin [ "-DMAC_CODESIGN_ID:BOOL=FALSE" ];
		actual = fish.cmakeFlags;
		message = "cmakeFlags changed";
	};
	env = { FISH_BUILD_VERSION = fish.version; };

	meta = fish.meta;

	passthru.updateScript = ''
		while true ; do
			output="$(nix eval --quiet --no-warn-dirty "''${_self}#$UPDATE_NIX_ATTR_PATH" 2>&1)"
			case "$output" in
				*derivation*)
					printInfo 'evaluation successful'
					break 2
					;;
				*fixup*)
					# run fixup command
					fixup="''${output#*<fixup>}"
					fixup="''${fixup%</fixup>*}"
					eval "$fixup"
					;;
				*)
					fatalError "$status"
					break 2
					;;
			esac
		done
	'';
}

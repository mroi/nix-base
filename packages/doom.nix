# Doom and Doom 2 game engine
{ lib, stdenvNoCC, fetchurl, undmg, writeText, doom1-gamedata ? null, doom2-gamedata ? null }:

stdenvNoCC.mkDerivation rec {
	pname = "doom";
	version = "5.0.4";

	src = let
		dashedVersion = lib.replaceString "." "-" (lib.removePrefix "g" version);
	in fetchurl {
		url = "https://github.com/MacSourcePorts/MSPBuildSystem/releases/download/UZDoom_5.0.4/UZDoom-5.0.4.dmg";
		hash = "sha256-Zb91LXNmPT0p+YOiGS9Daj5gREtTj/BO+khVeS63ADE=";
	};

	nativeBuildInputs = [ undmg ];
	sourceRoot = ".";
	__noChroot = true;

	patches = writeText "app-store-category.patch" ''
		--- a/UZDoom.app/Contents/Info.plist
		+++ b/UZDoom.app/Contents/Info.plist
		@@ -25,7 +25,7 @@
		     <key>NSHighResolutionCapable</key>
		     <true/>
		     <key>LSApplicationCategoryType</key>
		-    <string>public.app-category.games</string>
		+    <string>public.app-category.action-games</string>
		 </dict>
		 </plist>
		 
	'';

	installPhase = ''
		mkdir -p $out/Applications
		mv UZDoom.app $out/Applications/Doom.app
		cp ${./doom-icon.icns} $out/Applications/Doom.app/Contents/Resources/UZDoom.icns
	'' + lib.optionalString (doom1-gamedata != null) ''
		cp ${doom1-gamedata} $out/Applications/Doom.app/Contents/Resources/doom.wad
	'' + lib.optionalString (doom2-gamedata != null) ''
		cp ${doom2-gamedata} $out/Applications/Doom.app/Contents/Resources/doom2.wad
	'' + ''
		/usr/bin/codesign --remove-signature $out/Applications/Doom.app
		/usr/bin/codesign --sign - --deep $out/Applications/Doom.app
	'';
	dontFixup = true;

	passthru.updateScript = ''
		release=$(curl --silent https://api.github.com/repos/UZDoom/UZDoom/releases/latest | jq --raw-output .name)
		version=''${release#UZDoom }
		# fetch compiled version info from MacSourcePorts
		curl --silent 'https://api.github.com/repos/MacSourcePorts/MSPBuildSystem/releases?per_page=100' | \
			jq --raw-output '[.[] | select(.name | startswith("UZDoom"))] | sort_by(.updated_at)[-1] | .assets[0] | "\(.name) \(.browser_download_url) \(.digest)"' | \
			if read -r file url hash && test "$file" = "UZDoom-''${version}.dmg" ; then
				updateVersion version "$version"
				updateUrl url "$url"
				updateHash hash "$(nix hash convert --hash-algo sha256 --from base16 "''${hash#sha256:}")"
			else
				printWarning "MacSourcePorts does not have UZDoom $version precompiled"
				printInfo 'https://www.macsourceports.com/game/doom'
			fi
	'';
}

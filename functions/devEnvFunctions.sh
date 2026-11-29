#!/bin/bash

SetupDotnet() {
	mkdir -p ~/Downloads
	dotnet new install BenchmarkDotNet.Templates
	dotnet tool install --global csharpier

	if command -v xbps-install &>/dev/null; then
		sudo xbps-install -y graphviz
	fi

	if command -v pacman &>/dev/null; then
		sudo pacman -S graphviz --needed --noconfirm
	fi
}

SetupMariaMySqlDb() {
	sudo xbps-install -y mariadb
	EnableService mysqld
}

SetupJavaDevEnv() {
	if command -v xbps-install &>/dev/null; then
		sudo xbps-install -y openjdk11 openjdk intellij-idea-community-edition apache-maven gradle
	fi

	if command -v pacman &>/dev/null; then
		sudo pacman -S jdk25-openjdk jdk-openjdk maven gradle --needed --noconfirm
	fi

	mkdir -p ~/.local/share/jdtls/extensions/lombok
	wget -O ~/.local/share/jdtls/extensions/lombok/lombok.jar https://projectlombok.org/downloads/lombok.jar
}

SetupJavaScriptDevEnv() {
	if command -v xbps-install &>/dev/null; then
		sudo xbps-install -y nodejs
	fi

	npm i -g typescript
}

SetupPythonDev() {
	if command -v pacman &>/dev/null; then
		sudo pacman -S python-matplotlib python-pylint autopep8 --needed --noconfirm
	else
		pip3 install matplotlib pylint autopep8
	fi
}

BasicVimInstall() {

	if command -v xbps-install &>/dev/null; then
		sudo xbps-install -Sy the_silver_searcher python3-neovim tree-sitter tree-sitter-cli
		local version
		version=$(tree-sitter --version 2>/dev/null) || version=
		version=${version#tree-sitter }
		if ! printf '%s\n' 0.26.1 "${version%% *}" | sort -VC; then
			cargo install --locked --root "$HOME/.local" --version 0.26.1 tree-sitter-cli || return
		fi
	fi

	if command -v pacman &>/dev/null; then
		sudo pacman -S the_silver_searcher python-pynvim tree-sitter python-pynvim --noconfirm --needed
	fi
}

BasicNvimInstall() {
	if command -v pacman &>/dev/null; then
		sudo pacman -S ripgrep lazygit tree-sitter tree-sitter-cli python-pynvim fd --noconfirm --needed
	fi
}

SetupLanguageModelForLtex() (
	if [ ! -d ~/.cache/ngram-data/ ]; then
		mkdir -p ~/.cache/ngram-data
	fi

	if [ ! -d ~/.cache/ngram-data/de ]; then
		echo "Downloading german ngram data..."
		cd ~/Downloads/
		curl --output ngrams-de.zip https://languagetool.org/download/ngram-data/ngrams-de-20150819.zip
		unzip ngrams-de.zip
		mv de ~/.cache/ngram-data/
		rm ngrams-de.zip
	fi

	if [ ! -d ~/.cache/ngram-data/en ]; then
		echo "Downloading english ngram data..."
		cd ~/Downloads/
		curl --output ngrams-en.zip https://languagetool.org/download/ngram-data/ngrams-en-20150817.zip
		unzip ngrams-en.zip
		mv en ~/.cache/ngram-data/
		rm ngrams-en.zip
	fi
)

SetupLatex() {

	if command -v pacman &>/dev/null; then
		sudo pacman -S texlive texlive-langgerman texlive-doc biber --needed --noconfirm
		InstallAurPackage "ltex-ls-bin"
	fi

	SetupLanguageModelForLtex
}

InstallGoDev() {

	if command -v pacman &>/dev/null; then
		sudo pacman -S gopls --noconfirm --needed
	fi
}

SetupWordpressDev() {
	sudo npm -g install @wordpress/env
}

SetupMicrosandbox() {
	cargo install microsandbox
	sudo cp ~/.local/share/cargo/bin/microsandbox /usr/bin/msb
}

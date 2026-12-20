PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
CFGDIR ?= $(HOME)/.config/webbookmarker
DATADIR ?= $(HOME)/.local/share/webbookmarker

SCRIPT = webbookmarker.sh
TARGET = $(BINDIR)/webbookmarker

.PHONY: install uninstall check

install:
	mkdir -p "$(BINDIR)" "$(CFGDIR)" "$(DATADIR)"
	install -m 755 "$(SCRIPT)" "$(TARGET)"
	@[ -f "$(CFGDIR)/config" ] || install -m 644 config.example "$(CFGDIR)/config"
	@[ -f "$(DATADIR)/webbookmarks.tsv" ] || install -m 644 webbookmarks.example.tsv "$(DATADIR)/webbookmarks.tsv"
	@printf 'Instalado correctamente en %s\n' "$(TARGET)"

uninstall:
	rm -f "$(TARGET)"
	@printf 'Binario eliminado de %s (tus datos y config se han conservado)\n' "$(TARGET)"

check:
	@command -v shellcheck >/dev/null 2>&1 && shellcheck -s sh "$(SCRIPT)" install.sh || printf 'shellcheck no instalado\n'

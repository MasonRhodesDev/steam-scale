PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
LIBDIR ?= $(PREFIX)/lib
SHADOWDIR ?= $(BINDIR)
PKG_CONFIG ?= pkg-config
WAYLAND_SCANNER ?= $(shell $(PKG_CONFIG) --variable=wayland_scanner wayland-scanner)
WAYLAND_PROTOCOLS ?= $(shell $(PKG_CONFIG) --variable=pkgdatadir wayland-protocols)

DEPS = xcb xcb-randr wayland-client
CFLAGS ?= -O2 -g
CFLAGS += -Wall -Wextra -fPIC -Ibuild $(shell $(PKG_CONFIG) --cflags $(DEPS))
LDLIBS = $(shell $(PKG_CONFIG) --libs $(DEPS)) -ldl -lpthread -lm

XDG_OUTPUT = $(WAYLAND_PROTOCOLS)/unstable/xdg-output/xdg-output-unstable-v1.xml

all: build/libsteamscale.so

build:
	mkdir -p build

build/xdg-output-unstable-v1-client-protocol.h: $(XDG_OUTPUT) | build
	$(WAYLAND_SCANNER) client-header $< $@

build/xdg-output-unstable-v1-protocol.c: $(XDG_OUTPUT) | build
	$(WAYLAND_SCANNER) private-code $< $@

build/libsteamscale.so: src/steamscale.c build/xdg-output-unstable-v1-protocol.c build/xdg-output-unstable-v1-client-protocol.h
	$(CC) $(CFLAGS) $(LDFLAGS) -shared -o $@ src/steamscale.c build/xdg-output-unstable-v1-protocol.c $(LDLIBS)

LIB ?= build/libsteamscale.so
TESTDIR = build/tests
TEST_CFLAGS = -O2 -g -Wall -Wextra -fPIC

$(TESTDIR)/a/libSDL3.so.0 $(TESTDIR)/b/libSDL3.so.0: tests/fakes.c
	mkdir -p $(@D)
	$(CC) $(TEST_CFLAGS) -DCONTENT_SCALE=$(if $(filter $(TESTDIR)/a/%,$@),1.25f,1.75f) -shared -Wl,-soname,libSDL3.so.0 -o $@ $<

$(TESTDIR)/%/libclient.so: tests/client.c $(TESTDIR)/%/libSDL3.so.0
	$(CC) $(TEST_CFLAGS) -shared -o $@ $^ '-Wl,-rpath,$$ORIGIN'

$(TESTDIR)/steam: tests/host.c $(TESTDIR)/a/libclient.so $(TESTDIR)/b/libclient.so
	$(CC) $(TEST_CFLAGS) -o $@ $< -ldl

$(TESTDIR)/steamwebhelper: tests/host.c $(TESTDIR)/a/libSDL3.so.0
	$(CC) $(TEST_CFLAGS) -o $@ $< -Wl,--no-as-needed $(TESTDIR)/a/libSDL3.so.0 '-Wl,-rpath,$$ORIGIN/a' -ldl

check: $(LIB) $(TESTDIR)/steam $(TESTDIR)/steamwebhelper
	sh tests/run.sh $(LIB) $(TESTDIR)

install: all
	install -Dm755 build/libsteamscale.so $(DESTDIR)$(LIBDIR)/steam-scale/libsteamscale.so
	install -d $(DESTDIR)$(BINDIR)
	sed 's|@LIBDIR@|$(LIBDIR)|' src/steam-scale.in > $(DESTDIR)$(BINDIR)/steam-scale
	chmod 755 $(DESTDIR)$(BINDIR)/steam-scale
	if [ -n "$(SHADOWDIR)" ]; then install -d $(DESTDIR)$(SHADOWDIR) && ln -sf $(BINDIR)/steam-scale $(DESTDIR)$(SHADOWDIR)/steam; fi

uninstall:
	if [ "$$(readlink $(DESTDIR)$(SHADOWDIR)/steam)" = $(BINDIR)/steam-scale ]; then rm -f $(DESTDIR)$(SHADOWDIR)/steam; fi
	rm -f $(DESTDIR)$(LIBDIR)/steam-scale/libsteamscale.so $(DESTDIR)$(BINDIR)/steam-scale
	-rmdir $(DESTDIR)$(LIBDIR)/steam-scale

clean:
	rm -rf build

.PHONY: all check install uninstall clean

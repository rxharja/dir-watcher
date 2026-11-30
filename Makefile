CC            := gcc
CFLAGS_LOCAL  := -std=gnu99 -Wall -Wextra -Wswitch-enum 
CFLAGS_VENDOR := -std=c17 -g

BUILD         ?= release

ifeq ($(BUILD),release)
	CFLAGS_MODE   := -O2 
	BUILD_DIR     := build/release
else
	CFLAGS_MODE   := -g -fsanitize=address,undefined
	BUILD_DIR     := build/debug
endif

DEPFLAGS      := -MMD -MP 
CPPFLAGS      := -Iinclude -isystem vendor/tomlc17/src -D_GNU_SOURCE

SRCS          := $(wildcard src/*.c)
OBJS          := $(SRCS:src/%.c=$(BUILD_DIR)/%.o)
DEPS          := $(OBJS:.o=.d)

VENDOR_SRCS   := $(wildcard vendor/tomlc17/src/*.c)
VENDOR_OBJS   := $(VENDOR_SRCS:vendor/%.c=$(BUILD_DIR)/vendor/%.o)
VENDOR_DEPS   := $(VENDOR_OBJS:.o=.d)

TESTS         := $(wildcard tests/*.c)
TEST_OBJS     := $(filter-out $(BUILD_DIR)/main.o, $(OBJS))

PREFIX        ?= /usr/local
UNITDIR       ?= $(PREFIX)/lib/systemd/user
PRESETDIR     ?= $(PREFIX)/lib/systemd/user-preset

all: dir-watcher

dir-watcher: $(OBJS) $(VENDOR_OBJS)
	$(CC) $(CFLAGS_LOCAL) $(CFLAGS_MODE) $(CFLAGS) $(LDFLAGS) -o $(BUILD_DIR)/$@ $^
	@ln -s -f $(BUILD_DIR)/$@ $@

$(BUILD_DIR)/%.o: src/%.c 
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS_LOCAL) $(CFLAGS_MODE) $(CFLAGS) -o $@ -c $<

$(BUILD_DIR)/vendor/%.o: vendor/%.c 
	@mkdir -p $(@D)
	$(CC) $(DEPFLAGS) $(CFLAGS_VENDOR) $(CFLAGS_MODE) $(CFLAGS) -o $@ -c $<

# if I ever have to change the tomlc17 header and have its
# updates be caught by make
$(OBJS): $(wildcard vendor/tomlc17/src/*.h)

test: $(TESTS) $(TEST_OBJS) $(VENDOR_OBJS)
	$(CC) $(CFLAGS_LOCAL) $(CFLAGS_MODE) $(CFLAGS) $(CPPFLAGS) $(LDFLAGS) -o $(BUILD_DIR)/$@ $^
	@echo ""
	@echo "RUNNING TESTS with $(BUILD_DIR)/$@: "
	@$(BUILD_DIR)/$@

archive:
	@test -n "$(VERSION)" || { echo "VERSION is not set" >&2; exit 1; }
	@test "$$(git rev-parse --verify -q '$(VERSION)^{commit}')" = "$$(git rev-parse HEAD)" \
		|| { echo "tag $(VERSION) is missing or not on HEAD (git tag -fa $(VERSION))" >&2; exit 1; }
	@mkdir -p $(CURDIR)/dist
	@git archive --prefix=dir-watcher-$(VERSION)/ -o dist/dir-watcher-$(VERSION).tar $(VERSION) 
	@git -C vendor/tomlc17 archive --prefix=dir-watcher-$(VERSION)/vendor/tomlc17/ \
		-o $(CURDIR)/dist/tomlc17.tar $$(git rev-parse $(VERSION):vendor/tomlc17)
	@tar --concatenate --file=dist/dir-watcher-$(VERSION).tar dist/tomlc17.tar
	@rm dist/tomlc17.tar
	@gzip -f dist/dir-watcher-$(VERSION).tar

rpm: archive
	@rpmbuild -ta --define "_topdir $(CURDIR)/dist" dist/dir-watcher-$(VERSION).tar.gz

install:
	@install -Dm755 $(BUILD_DIR)/dir-watcher $(DESTDIR)$(PREFIX)/bin/dir-watcher
	@install -Dm644 systemd/dir-watcher.service $(DESTDIR)$(UNITDIR)/dir-watcher.service
	@install -Dm644 systemd/90-dir-watcher.preset $(DESTDIR)$(PRESETDIR)/90-dir-watcher.preset

clean:
	rm -rf build dist dir-watcher

.PHONY: all clean archive rpm install test

-include $(DEPS) $(VENDOR_DEPS)

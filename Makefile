# Copyright 2023-2026 Robert Kidd
#
# This file is part of AGuide Viewer.
#
# AGuide Viewer is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# AGuide Viewer is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
# General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with AGuide Viewer. If not, see
# <https://www.gnu.org/licenses/>.

all: aguide.xpi

SRCS=aguide.html \
	prefs.html \
	aguide.js \
	prefs.js \
	scan.js \
	utils.js \
	tokenbuffer.js \
	background.js \
	manifest.json \
	icon*.png \
	aguide.css \
	README.md \
	README.guide \
	COPYING \
	_locales/*/messages.json

aguide.xpi: $(SRCS)
	zip $@ $^

# make VERSION=vers [FORCE=-f] dist
# Before make dist
#   Update version in README.md and README.guide
#   Update CHANGELOG
dist: clean tag
	mkdir -p distfiles
	make aguide.xpi
	cp aguide.xpi distfiles/aguide-$(VERSION)-unsigned.xpi
	git archive -o distfiles/aguide-$(VERSION).tar.gz "v$(VERSION)"
	git archive -o distfiles/aguide-$(VERSION).zip "v$(VERSION)"
	cp CHANGELOG distfiles

# make VERSION=vers [FORCE=-f] tag
GS=git status --porcelain --untracked-files=no
tag:
	@test -n "$(VERSION)" || (echo "usage: make VERSION=vers tag" && false)
	@test -z "`$(GS)`" -o -n "$(DIRTY_OK)" || (echo "Uncommitted changes exist in tree; set DIRTY_OK to bypass" && false)
	jq -M '.version = "$(VERSION)"' manifest.json > manifest.json.tmp && mv manifest.json.tmp manifest.json
	sed -e 's/{{VERSION}}/$(VERSION)/g' < README.md.in > README.md
	sed -e 's/{{VERSION}}/$(VERSION)/g' < README.guide.in > README.guide
	test -z "`git diff manifest.json`" || git commit -m "Tagging version $(VERSION)" manifest.json README.md README.guide
	git tag $(FORCE) -m "Tagging version $(VERSION)" "v$(VERSION)"
	@echo "*** Push tag with \`git push origin v$(VERSION)\` ***"

README.%: README.%.in
	@test -n "$(VERSION)" || (echo "usage: make VERSION=vers $@" && false)
	sed -e 's/{{VERSION}}/$(VERSION)/g' < $< > $@

aguide-tester-image:
	docker build -f Dockerfile.test -t aguide-tester .

test:
	docker run -v `pwd`:`pwd` -v /etc/passwd:/etc/passwd:ro --rm --entrypoint "" aguide-tester sh -c "su -s /bin/sh $(USER) -c 'export NODE_PATH=/usr/local/lib/node_modules; cd `pwd` && npx mocha'"

clean:
	-rm -f aguide.xpi
	-rm -f distfiles

.PHONY: clean tag dist test

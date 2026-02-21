PREFIX = /usr/local
SRCDIR = /Users/master/.openclaw/workspace/knowledge/theology/summa

summa: summa.sh summa.awk summa.tsv
	cat summa.sh > $@
	echo 'exit 0' >> $@
	echo '#EOF' >> $@
	tar czf - summa.awk summa.tsv >> $@
	chmod +x $@

summa.tsv: build-data.sh
	sh build-data.sh $(SRCDIR) > $@

test: summa.sh
	shellcheck -s sh summa.sh
	shellcheck -s sh build-data.sh

clean:
	rm -f summa summa.tsv

install: summa
	mkdir -p $(DESTDIR)$(PREFIX)/bin
	cp -f summa $(DESTDIR)$(PREFIX)/bin
	chmod 755 $(DESTDIR)$(PREFIX)/bin/summa

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/summa

.PHONY: test clean install uninstall

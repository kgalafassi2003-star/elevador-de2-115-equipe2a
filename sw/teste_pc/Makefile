CC     ?= gcc
CFLAGS  = -std=c99 -Wall -Wextra -O2 -I../app

all: test_elevador
	./test_elevador

test_elevador: test_elevador.c ../app/elevador.c ../app/elevador.h
	$(CC) $(CFLAGS) -o $@ test_elevador.c ../app/elevador.c -lm

clean:
	rm -f test_elevador

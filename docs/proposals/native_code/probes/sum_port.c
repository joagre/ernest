/* The same sum in a process of its own: a frame of a 4-byte length and the
 * bytes in, a frame of 8 bytes out. With the argument `loop` it answers once
 * and then never returns, and with `watch` too a thread ends it when the
 * node has closed its input. */
#define _GNU_SOURCE
#include <poll.h>
#include <pthread.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

static unsigned char buffer[1 << 24];

static int read_whole(unsigned char *to, size_t size)
{
    while (size > 0) {
        ssize_t got = read(0, to, size);
        if (got <= 0)
            return 0;
        to += got;
        size -= (size_t)got;
    }
    return 1;
}

static void *watch(void *unused)
{
    struct pollfd input = {0, 0, 0};
    (void)unused;
    while (poll(&input, 1, -1) >= 0)
        if (input.revents & (POLLHUP | POLLERR))
            _exit(0);
    return NULL;
}

static int answer(uint64_t total)
{
    unsigned char frame[12] = {0, 0, 0, 8};
    for (int i = 0; i < 8; i++)
        frame[4 + i] = (unsigned char)(total >> (56 - 8 * i));
    return write(1, frame, sizeof frame) == (ssize_t)sizeof frame;
}

int main(int argc, char **argv)
{
    unsigned char head[4];
    pthread_t watcher;
    if (argc > 2 && strcmp(argv[2], "watch") == 0)
        pthread_create(&watcher, NULL, watch, NULL);
    if (argc > 1 && strcmp(argv[1], "loop") == 0) {
        volatile uint64_t turns = 0;
        answer(0);
        for (;;)
            turns++;
    }
    while (read_whole(head, sizeof head)) {
        size_t size = (size_t)head[0] << 24 | (size_t)head[1] << 16 | (size_t)head[2] << 8 | head[3];
        uint64_t total = 0;
        if (size > sizeof buffer || !read_whole(buffer, size))
            return 1;
        for (size_t i = 0; i < size; i++)
            total += buffer[i];
        if (!answer(total))
            return 1;
    }
    return 0;
}

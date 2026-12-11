#define _POSIX_C_SOURCE 200809L
#include <dirent.h>
#include <errno.h>
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

static volatile sig_atomic_t g_running = 1;

static void handle_sig(int sig) {
    (void)sig;
    g_running = 0;
}

static double monotonic_sec(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

static void sleep_ms(long ms) {
    struct timespec ts;
    ts.tv_sec = ms / 1000;
    ts.tv_nsec = (ms % 1000) * 1000000L;
    while (nanosleep(&ts, &ts) == -1 && errno == EINTR && g_running) {
    }
}

static int find_hypr_socket(char *out, size_t out_sz) {
    const char *runtime = getenv("XDG_RUNTIME_DIR");
    char fallback_runtime[64];
    if (!runtime || !runtime[0]) {
        snprintf(fallback_runtime, sizeof(fallback_runtime), "/run/user/%u", (unsigned)getuid());
        runtime = fallback_runtime;
    }

    const char *sig = getenv("HYPRLAND_INSTANCE_SIGNATURE");
    if (sig && sig[0]) {
        snprintf(out, out_sz, "%s/hypr/%s/.socket.sock", runtime, sig);
        if (access(out, F_OK) == 0) return 1;
    }

    char hypr_dir[512];
    snprintf(hypr_dir, sizeof(hypr_dir), "%s/hypr", runtime);
    DIR *dir = opendir(hypr_dir);
    if (!dir) return 0;

    time_t best_mtime = 0;
    int found = 0;
    struct dirent *ent;
    while ((ent = readdir(dir)) != NULL) {
        if (ent->d_name[0] == '.') continue;
        char cand[512];
        struct stat st;
        int n = snprintf(cand, sizeof(cand), "%s/%s/.socket.sock", hypr_dir, ent->d_name);
        if (n < 0 || (size_t)n >= sizeof(cand)) continue;
        if (stat(cand, &st) == 0) {
            if (!found || st.st_mtime >= best_mtime) {
                best_mtime = st.st_mtime;
                snprintf(out, out_sz, "%s", cand);
                found = 1;
            }
        }
    }
    closedir(dir);
    return found;
}

static int query_cursorpos(const char *sock_path, double *ox, double *oy) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return 0;

    struct timeval tv = { .tv_sec = 0, .tv_usec = 200000 };
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));

    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    if (strlen(sock_path) >= sizeof(addr.sun_path)) {
        close(fd);
        return 0;
    }
    strcpy(addr.sun_path, sock_path);

    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        close(fd);
        return 0;
    }

    const char cmd[] = "cursorpos";
    if (send(fd, cmd, sizeof(cmd) - 1, 0) < 0) {
        close(fd);
        return 0;
    }

    char buf[128];
    ssize_t n = recv(fd, buf, sizeof(buf) - 1, 0);
    close(fd);
    if (n <= 0) return 0;
    buf[n] = '\0';

    double x = 0.0, y = 0.0;
    if (sscanf(buf, "%lf , %lf", &x, &y) != 2) return 0;
    *ox = x;
    *oy = y;
    return 1;
}

int main(void) {
    signal(SIGTERM, handle_sig);
    signal(SIGINT, handle_sig);
    signal(SIGPIPE, handle_sig);

    char sock_path[512] = {0};
    int has_sock = find_hypr_socket(sock_path, sizeof(sock_path));
    int has_last = 0;
    double last_x = 0.0, last_y = 0.0;
    double last_move = monotonic_sec();

    while (g_running) {
        if (!has_sock || access(sock_path, F_OK) != 0) {
            has_sock = find_hypr_socket(sock_path, sizeof(sock_path));
            if (!has_sock) {
                sleep_ms(500);
                continue;
            }
        }

        double x = 0.0, y = 0.0;
        if (!query_cursorpos(sock_path, &x, &y)) {
            has_sock = 0;
            sleep_ms(500);
            continue;
        }

        double now = monotonic_sec();
        if (!has_last || fabs(x - last_x) >= 0.5 || fabs(y - last_y) >= 0.5) {
            last_x = x;
            last_y = y;
            has_last = 1;
            last_move = now;
            if (printf("%.1f,%.1f\n", x, y) < 0 || fflush(stdout) != 0) {
                break;
            }
        }

        double idle = now - last_move;
        if (idle < 0.25) {
            sleep_ms(33);    /* ~30 Hz while moving */
        } else if (idle < 1.2) {
            sleep_ms(100);   /* 10 Hz settling */
        } else {
            sleep_ms(400);   /* 2.5 Hz idle */
        }
    }

    return 0;
}

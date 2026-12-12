// Afficheur 7 segments de la X98H Pro : contrôleur TM1623 sur trois broches (données PC2, horloge PC7,
// sélection PC12), piloté par /dev/gpiochip1. Câblage relevé dans le noyau d'origine de la box
// (MDrv_TM1623_*, Led_Time_Display, table des caractères) : un octet de la mémoire d'affichage par segment
// (adresses paires 0 à 12, segments a à g) ; dans chaque octet, les chiffres sont
// les bits 0x80, 0x40, 0x20 et 0x10 de gauche à droite, les bits bas allument les icônes de la façade.
//   x98h-vfd heure          affiche HH:MM, mis à jour chaque seconde (service)
//   x98h-vfd texte 12AB     affiche 4 caractères
//   x98h-vfd brut b0..b13   écrit les 14 octets de la mémoire d'affichage (essais)
#include <fcntl.h>
#include <linux/gpio.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

enum { DIO, CLK, STB };
static int lignes = -1;
static unsigned valeurs;

static void poser(int ligne, int v) {
    struct gpio_v2_line_values lv = { .bits = (unsigned long long)(v ? 1 : 0) << ligne,
                                      .mask = 1ULL << ligne };
    ioctl(lignes, GPIO_V2_LINE_SET_VALUES_IOCTL, &lv);
}
static void pause_us(void) { struct timespec t = { 0, 2000 }; nanosleep(&t, NULL); }

static void octet(unsigned char b) {  // poids faible d'abord, donnée lue sur le front montant
    for (int i = 0; i < 8; i++) {
        poser(CLK, 0); poser(DIO, b & 1); pause_us(); poser(CLK, 1); pause_us(); b >>= 1;
    }
}
static void commande(unsigned char c) { poser(STB, 0); pause_us(); octet(c); poser(STB, 1); pause_us(); }

static void ecrire(const unsigned char ram[14]) {
    commande(0x03);              // 7 grilles, 10 segments (comme MDrv_TM1623_Init)
    commande(0x40);              // écriture, adresse auto-incrémentée
    poser(STB, 0); pause_us(); octet(0xC0);
    for (int i = 0; i < 14; i++) octet(ram[i]);
    poser(STB, 1); pause_us();
    commande(0x8F);              // affichage allumé, luminosité maximale
}

// Codage 7 segments standard : bit 0 = a (haut), 1 = b, 2 = c, 3 = d, 4 = e, 5 = f, 6 = g (milieu) ; le
// segment k est à l'adresse 2k (relevé sur la box ; la table de caractères du noyau d'origine ne s'y applique pas).
static const struct { char c; unsigned char code; } police[] = {
    {'0',0x3F},{'1',0x06},{'2',0x5B},{'3',0x4F},{'4',0x66},{'5',0x6D},{'6',0x7D},{'7',0x07},{'8',0x7F},
    {'9',0x6F},{'A',0x77},{'b',0x7C},{'C',0x39},{'c',0x58},{'d',0x5E},{'E',0x79},{'F',0x71},{'H',0x76},
    {'h',0x74},{'I',0x30},{'i',0x10},{'L',0x38},{'n',0x54},{'O',0x3F},{'o',0x5C},{'P',0x73},{'r',0x50},
    {'S',0x6D},{'t',0x78},{'U',0x3E},{'u',0x1C},{'-',0x40},{' ',0x00},
};
static unsigned char code_de(char c) {
    for (size_t i = 0; i < sizeof police / sizeof police[0]; i++) if (police[i].c == c) return police[i].code;
    return 0;
}
static const unsigned char masque_chiffre[4] = { 0x80, 0x40, 0x20, 0x10 };

static void texte(const char *s, int deux_points) {
    unsigned char ram[14] = { 0 };
    for (int d = 0; d < 4 && s[d]; d++) {
        unsigned char c = code_de(s[d]);
        for (int k = 0; k < 7; k++) if (c & (1 << k)) ram[2 * k] |= masque_chiffre[d];
    }
    if (deux_points) ram[8] |= 0x08;  // deux points de l'heure (MDrv_Test du noyau d'origine)
    ecrire(ram);
}

static void eteindre(void) {
    commande(0x80);              // affichage éteint (veille ou arrêt)
}

static void sur_arret(int sig) {
    (void)sig;
    if (lignes >= 0) eteindre();
    _exit(0);
}

static int ecran_allume(void) {
    int fd = open("/sys/class/drm/card0-HDMI-A-1/dpms", O_RDONLY);
    if (fd < 0) return 1;        // si absent, garder l'afficheur allumé
    char buf[16] = { 0 };
    ssize_t n = read(fd, buf, sizeof buf - 1);
    close(fd);
    return n <= 0 || strncmp(buf, "Off", 3) != 0;
}

int main(int argc, char **argv) {
    int puce = open("/dev/gpiochip1", O_RDWR);
    if (puce < 0) { perror("gpiochip1"); return 1; }
    struct gpio_v2_line_request req = { .offsets = { 66, 71, 76 }, .num_lines = 3 };
    strcpy(req.consumer, "x98h-vfd");
    req.config.flags = GPIO_V2_LINE_FLAG_OUTPUT;
    if (ioctl(puce, GPIO_V2_GET_LINE_IOCTL, &req) < 0) { perror("lignes"); return 1; }
    lignes = req.fd;
    poser(STB, 1); poser(CLK, 1); poser(DIO, 1);
    signal(SIGTERM, sur_arret);
    signal(SIGINT, sur_arret);
    if (argc >= 3 && !strcmp(argv[1], "texte")) { texte(argv[2], 0); return 0; }
    if (argc >= 2 && !strcmp(argv[1], "brut")) {
        unsigned char ram[14] = { 0 };
        for (int i = 0; i < 14 && i + 2 < argc; i++) ram[i] = strtoul(argv[i + 2], NULL, 0);
        ecrire(ram); return 0;
    }
    if (argc >= 2 && !strcmp(argv[1], "heure")) {
        int etait_allume = 1;
        for (;;) {
            if (ecran_allume()) {
                time_t t = time(NULL); struct tm l; localtime_r(&t, &l);
                char s[5]; snprintf(s, sizeof s, "%02d%02d", l.tm_hour, l.tm_min);
                texte(s, l.tm_sec % 2 == 0);
                etait_allume = 1;
            } else if (etait_allume) {
                eteindre();
                etait_allume = 0;
            }
            sleep(1);
        }
    }
    fprintf(stderr, "usage : %s heure | texte ABCD | brut b0 .. b13\n", argv[0]);
    return 2;
}

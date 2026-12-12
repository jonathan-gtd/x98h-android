#!/usr/bin/env python3
"""Rend une image GloDroid sunxi amorçable par un BROM qui ne lit que 8 Kio.

GloDroid place SPL + U-Boot à 128 Kio (partition bootloader) et garde une GPT
de 128 entrées (1-17 Kio). La table est réduite à 56 entrées (1-8 Kio, primaire
et secours), puis le chargeur est recopié à 8 Kio.
Usage : spl-8k.py <image ou périphérique>
"""
import struct, sys, zlib, os

def lire(f, off, n):
    f.seek(off); return f.read(n)

def reduire(f, lba_hdr, nb):
    h = bytearray(lire(f, lba_hdr * 512, 512))
    assert h[:8] == b'EFI PART', 'pas de GPT'
    taille_h, = struct.unpack('<I', h[12:16])
    lba_ent, = struct.unpack('<Q', h[72:80])
    n, sz = struct.unpack('<II', h[80:88])
    ents = lire(f, lba_ent * 512, n * sz)
    assert not ents[nb * sz:].strip(b'\0'), 'entrées au-delà de %d' % nb
    h[80:84] = struct.pack('<I', nb)
    h[88:92] = struct.pack('<I', zlib.crc32(ents[:nb * sz]))
    h[16:20] = b'\0' * 4
    h[16:20] = struct.pack('<I', zlib.crc32(bytes(h[:taille_h])))
    f.seek(lba_hdr * 512); f.write(h)
    return struct.unpack('<Q', h[32:40])[0]  # LBA de l'autre en-tête

with open(sys.argv[1], 'r+b') as f:
    secours = reduire(f, 1, 56)
    reduire(f, secours, 56)
    p1 = lire(f, 128 * 1024, 2 * 1024 * 1024 - 128 * 1024)
    assert p1[4:12] == b'eGON.BT0', 'pas de SPL à 128 Kio'
    blob = p1.rstrip(b'\0')
    blob += b'\0' * (-len(blob) % 512)
    f.seek(8 * 1024); f.write(blob)
    f.flush(); os.fsync(f.fileno())
    print('GPT : 56 entrées ; chargeur de %d octets copié à 8 Kio' % len(blob))

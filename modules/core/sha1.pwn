/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/core/sha1.pwn
 Implementacion compacta de SHA-1 (hex) para hashear contrasenas.
=============================================================================*/

#if defined _includes_sha1
    #endinput
#endif
#define _includes_sha1

stock rol32(x, s)
{
    return ((x << s) | (x >> (32 - s))) & 0xFFFFFFFF;
}

stock SHA1Hash(const input[], output[41])
{
    new len = strlen(input);
    if (len > 2048) len = 2048;

    // mensaje relleno (padding)
    new padded[2240];
    for (new i = 0; i < len; i++) padded[i] = input[i] & 0xFF;
    new p = len;
    padded[p++] = 0x80;
    while (p % 64 != 56) padded[p++] = 0;

    // longitud en bits (big endian, 64 bits)
    new bits = len * 8;
    for (new i = 0; i < 8; i++)
        padded[p + i] = (bits >> ((7 - i) * 8)) & 0xFF;
    p += 8;

    // variables iniciales
    new h0 = 0x67452301, h1 = 0xEFCDAB89, h2 = 0x98BADCFE, h3 = 0x10325476, h4 = 0xC3D2E1F0;

    new w[80];
    for (new off = 0; off < p; off += 64)
    {
        for (new i = 0; i < 16; i++)
            w[i] = (padded[off + i * 4] << 24) | (padded[off + i * 4 + 1] << 16) |
                   (padded[off + i * 4 + 2] << 8) | padded[off + i * 4 + 3];
        for (new j = 16; j < 80; j++)
            w[j] = rol32(w[j - 3] ^ w[j - 8] ^ w[j - 14] ^ w[j - 16], 1);

        new a = h0, b = h1, c = h2, d = h3, e = h4;
        for (new k = 0; k < 80; k++)
        {
            new f, kkc;
            if (k < 20)       { f = (b & c) | ((~b) & d);          kkc = 0x5A827999; }
            else if (k < 40)  { f = b ^ c ^ d;                     kkc = 0x6ED9EBA1; }
            else if (k < 60)  { f = (b & c) | (b & d) | (c & d);   kkc = 0x8F1BBCDC; }
            else              { f = b ^ c ^ d;                     kkc = 0xCA62C1D6; }

            new temp = (rol32(a, 5) + f + e + kkc + w[k]) & 0xFFFFFFFF;
            e = d;
            d = c;
            c = rol32(b, 30);
            b = a;
            a = temp;
        }
        h0 = (h0 + a) & 0xFFFFFFFF;
        h1 = (h1 + b) & 0xFFFFFFFF;
        h2 = (h2 + c) & 0xFFFFFFFF;
        h3 = (h3 + d) & 0xFFFFFFFF;
        h4 = (h4 + e) & 0xFFFFFFFF;
    }

    new hval[5];
    hval[0] = h0; hval[1] = h1; hval[2] = h2; hval[3] = h3; hval[4] = h4;
    new nib[17] = "0123456789abcdef";
    new pos = 0;
    for (new i = 0; i < 5; i++)
    {
        new v = hval[i];
        for (new k = 3; k >= 0; k--)
        {
            new b = (v >> (k * 8)) & 0xFF;
            output[pos] = nib[b >> 4];
            output[pos + 1] = nib[b & 0xF];
            pos += 2;
        }
    }
    output[40] = '\0';
}


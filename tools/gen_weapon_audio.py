"""Render the 15 melee impact masters and a listening reel in shop order."""
from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets/audio/weapons"
RATE = 48000
# Air sweep (Hz), resonances (Hz), decay, echo delays, impact weight, character.
VOICES = {
    "wooden_katana": (1860, 285, [587, 1174, 1760], .13, [.035], .85, "draw"),
    "iron_kunai_blade": (3980, 1160, [1397, 2095, 3520], .095, [.017], .58, "point"),
    "gale_wind_katana": (1150, 3760, [932, 1397, 1864], .14, [.068, .13], .53, "wind"),
    "dusk_mace": (1420, 118, [196, 294, 392, 588], .21, [.11, .182], 1.4, "weight"),
    "sunstone_cleaver": (2210, 153, [165, 330, 660], .116, [.032, .081], 1.55, "fire"),
    "coral_fan": (3280, 1470, [988, 1482, 1976], .102, [.049, .088], .39, "water"),
    "frostbite_greatsword": (3600, 240, [830, 1661, 2490, 3322], .16, [.047, .092], 1.13, "glass"),
    "twin_fang_blades": (3640, 850, [1174, 1760, 2349], .114, [.073], .79, "twin"),
    "stormbreaker_odachi": (3900, 89, [93, 184, 622, 2188], .15, [.016, .066, .1], 1.87, "storm"),
    "void_rift_katana": (98, 2270, [110, 165, 330], .224, [.084, .161], 1.2, "void"),
    "dragon_halberd": (2580, 132, [123, 184, 366, 735], .174, [.035, .114], 1.42, "fire"),
    "crimson_demon_blade": (550, 3080, [349, 523, 1047], .149, [.045, .114], 1.21, "fire"),
    "astral_chakram": (1160, 3280, [659, 989, 1318, 1976], .183, [.066, .143], .67, "orbit"),
    "celestial_rail_blade": (3350, 685, [784, 1175, 1568, 1976, 2350], .194, [.063, .122], .78, "glass"),
    "glacial_sovereign": (3140, 335, [1318, 988, 659, 494, 329], .209, [.052, .101, .161], 1.08, "glass"),
}


def render(index, start, end, modes, decay, echoes, weight, kind):
    rng = np.random.default_rng(931 + index)
    t = np.arange(int(1.04 * RATE)) / RATE
    tau = 2 * np.pi

    def noise(width):
        return np.convolve(rng.normal(size=t.shape), np.ones(width) / np.sqrt(width), mode="same")

    def phase(hz):
        return np.cumsum(hz) * tau / RATE

    # Fast-moving air with a gliding spectral peak, then the close impact.
    u = np.maximum(t - .031, 0)
    glide = end + (start - end) * np.exp(-t * 17)
    hiss = .38 * noise(61) * np.sin(phase(glide)) + .19 * noise(13)
    sig = hiss * (1 - np.exp(-t * 105)) * np.exp(-t * (10 if kind == "wind" else 19))
    sig += weight * np.sin(tau * (u * 63 + 3.3 * (1 - np.exp(-u * 73)))) * np.exp(-u * 25)
    sig += noise(4) * .39 * (u > 0) * np.exp(-u * 79)

    # The ring and elemental details sit behind the impact transient.
    for j, hz in enumerate(modes):
        v = np.maximum(u - j * (.038 if kind in {"orbit", "glass", "water"} else .002), 0)
        drift = .017 * np.sin(v * 33) if kind in {"orbit", "void"} else 0
        ring = np.sin(phase(hz * (1 + drift) * (v > 0)))
        sig += .39 * ring * (1 - np.exp(-v * 520)) * np.exp(-v / decay) / (1 + j * .48)

    if kind in {"storm", "fire"}:
        static = noise(2)
        for at in rng.uniform(.04, .32, 34):
            sig += static * .22 * np.exp(-np.abs(t - at) * (800 if kind == "storm" else 430))
    if kind in {"weight", "storm"}:
        sig += .78 * np.sin(tau * u * 61) * (1 - np.exp(-u * 95)) * np.exp(-u * 11)
    if kind in {"orbit", "void"}:
        sig += .22 * np.sin(phase(455 + np.sin(t * 38) * 175)) * np.sin(t * 30) * np.exp(-t * 7)
    if kind == "water":
        for at, freq in zip(rng.uniform(.03, .24, 13), rng.uniform(920, 1860, 13)):
            v = np.maximum(t - at, 0)
            sig += .13 * np.sin(tau * freq * v * (1 + v * 7)) * np.exp(-v * 45)

    # A short steel rasp across the edge, followed by a detuned overtone.
    grit = noise(11) - noise(43) * .24
    sig += .135 * grit * (u > 0) * np.exp(-u * 39)
    sig += .14 * np.sin(tau * modes[-1] * 1.007 * u) * (1 - np.exp(-u*110)) * np.exp(-u/decay)
    dry = sig.copy()
    for j, offset in enumerate(echoes):
        k = round(offset * RATE)
        sig[k:] += dry[:-k] * (.8 if kind == "twin" else .37) / (j + 1)
    sig *= np.clip((t[-1] - t) * 12, 0, 1)
    # Match perceived punch across light and heavy weapons, keep 1.5 dB headroom.
    rms = np.sqrt(np.mean(sig[: RATE // 3] ** 2))
    return (np.tanh(sig * (.21 / rms)) * 27500).astype("<i2")


def save(path, samples):
    with wave.open(str(path), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(samples.tobytes())


if __name__ == "__main__":
    ROOT.mkdir(parents=True, exist_ok=True)
    reel = []
    for i, (name, params) in enumerate(VOICES.items()):
        strike = render(i, *params)
        save(ROOT / (name + ".wav"), strike)
        reel.append(strike)
    save(ROOT.parent / "weapon-preview.wav", np.concatenate(reel))

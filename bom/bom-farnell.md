# Farnell UK BOM — pico-thing v1.0.1

Pricing/stock pulled via web search against `uk.farnell.com` on 2026-05-17. The Farnell API was not configured (`ELEMENT14_API_KEY` not set), so prices below are from search-result snippets and product pages — **re-verify before ordering**; Farnell tier-pricing and stock change daily.

The full machine-readable BOM is in [`bom-farnell.csv`](bom-farnell.csv). This document highlights the parts that needed judgement calls.

## Source-of-truth status

- Schematic uses the `Farnell` field name (mapped from canonical `element14`). The analyzer currently shows **0 MPNs and only 2 Farnell SKUs populated** in the schematic — every other line was looked up from scratch.
- Existing populated lines: `STPS60L30CW → 1749256`, `TN0606 → 2851582` (note: 2851582 is the older non-RoHS SKU; the live RoHS SKU is **2851581** for TN0604N3-G).

## Obsolete / surplus-only — user sources from eBay

| Ref(s) | Part | Note |
|---|---|---|
| U102 | **MC6809E** | Motorola — long-obsolete. |
| U201, U202 | **AM93L422** | AMD 256×4 SRAM, 1980s vintage. Used as the DAT-register store. |
| U403, U404 | **74ABT652** | Registered transceiver — user has personal stash (special order, not Farnell-stocked). |
| Q103, Q105 | TN0606 | Schematic spec is TN0606 (Supertex). Microchip's pin-compatible **TN0604N3-G** (Farnell 2851581) is in stock if eBay supply dries up. |
| Q104 | TP0606 | Microchip's **TP0604N3-G** (Farnell 2851584) is the equivalent. |

## Active semiconductors — confirmed at Farnell

| Ref(s) | Qty | MPN | Mfr | Farnell | Unit @1 |
|---|---|---|---|---|---|
| U101, U105, U208, U402 | 4 | **ATF22V10C-15PU** | Microchip | [1551770](https://uk.farnell.com/microchip/atf22v10c-15pu/spld-500-gate-5v-15ns-pdip24/dp/1551770) | £2.12 |
| U103 | 1 | **SN74HCT125N** | TI | [3119510](https://uk.farnell.com/texas-instruments/sn74hct125n/logic-bus-buff-tri-st-qd-14dip/dp/3119510) | £0.78 |
| U107 | 1 | **TL431ACLP** | TI | [9593543](https://uk.farnell.com/texas-instruments/tl431aclp/shunt-reg-adj-2-5-36v-to-92-431/dp/9593543) | £0.27 |
| U106 | 1 | **DS12885** | Maxim/ADI | [2515422](https://uk.farnell.com/maxim-integrated-products/ds12885/dp/2515422) | (check) |
| U203, U204, U501, U502 | 4 | **AS6C4008-55PCN** | Alliance Memory | [1562900](https://uk.farnell.com/alliance-memory/as6c4008-55pcn/ic-sram-4mb-5-5v-512kx8-32pdip/dp/1562900) | £0.83 |
| U205, U206, U207 | 3 | **74HCT541N** | Nexperia | [382425](https://uk.farnell.com/nexperia/74hct541n/ic-74hct-cmos-74hct541-dip20-5v/dp/382425) | £0.45 |
| U405 | 1 | **TL7705BCP** | TI | [2323742](https://uk.farnell.com/texas-instruments/tl7705bcp/voltage-supervisor-1-8ma-18v-dip/dp/2323742) | £1.45 |
| Q101, Q102 | 2 | **SUP90P06-09L-E3** | Vishay | [1684069](https://uk.farnell.com/vishay/sup90p06-09l-e3/mosfet-p-to-220/dp/1684069) | £1.85 |
| Q401 | 1 | **BC547B** | onsemi | [1017673](https://uk.farnell.com/on-semiconductor/bc547b/transistor-npn-to-92/dp/1017673) | £0.07 |
| D109, D601 | 2 | **STPS60L30CW** | STMicro | [1749256](https://uk.farnell.com/stmicroelectronics/stps60l30cw/diode-schottky-30v-30a-to-247/dp/1749256) | £2.85 |

(Substitution note: **TL7705BCP** is the in-production B-grade replacement for the schematic's TL7705**A** — same DIP-8 pinout, tighter spec.)

## Tulip / turned-pin DIP sockets

All DIP ICs get **turned-pin "tulip" sockets** per user preference. Recommended series: **Multicomp Pro 2227MC** (beryllium-copper, in stock at Farnell) — alternative for higher build quality: **Preci-Dip 110-87** series.

| Footprint | Used for | Qty | Multicomp Pro | Farnell |
|---|---|---|---|---|
| DIP-8 narrow (7.62mm) | U405 | 1 | 2227MC-08-03-18-F1 | [1103844](https://uk.farnell.com/multicomp/2227mc-08-03-18-f1/socket-ic-dil-0-3-8way/dp/1103844) |
| DIP-14 narrow | U103 | 1 | 2227MC-14-03-10-F1 | [1103845](https://uk.farnell.com/multicomp/2227mc-14-03-10-f1/socket-ic-dil-0-3-14way/dp/1103845) |
| DIP-20 narrow | U205, U206, U207 | 3 | 2227MC-20-03-09-F1 *(verify suffix on Farnell)* | search "2227MC-20-03" |
| **DIP-22 0.4" (10.16mm)** | U201, U202 | 2 | **— rare —** | see note below |
| DIP-24 narrow | U101, U105, U208, U402, U106, U403, U404 | 7 | 2227MC-24-03-F1 (pack of 20) | [1103836](https://uk.farnell.com/multicomp-pro/2227mc-24-03-f1/socket-ic-dil-tube-20-24way-pk20/dp/1103836) |
| DIP-32 wide (15.24mm) | U203, U204, U501, U502 | 4 | 2227MC-32-06-06-F1 | [1103853](https://uk.farnell.com/multicomp/2227mc-32-06-06-f1/socket-ic-dil-0-6-32way/dp/1103853) |
| DIP-40 wide | U102 | 1 | 2227MC-40-06-05-F1 | [1103855](https://uk.farnell.com/multicomp/2227mc-40-06-05-f1/socket-ic-dil-0-6-40way/dp/1103855) |

Preci-Dip alternatives at Farnell that I confirmed exist: 110-87-308 ([2839831](https://uk.farnell.com/preci-dip/110-87-308-41-001101/dip-socket-8pos-2-54mm-th/dp/2839831)), 110-87-314 ([2839825](https://uk.farnell.com/preci-dip/110-87-314-41-001101/dip-socket-14pos-2-54mm-th/dp/2839825)), 110-87-316 ([2839830](https://uk.farnell.com/preci-dip/110-87-316-41-001101/dip-socket-16pos-2-54mm-th/dp/2839830)), 110-87-640 ([2839829](https://uk.farnell.com/preci-dip/110-87-640-41-001101/dip-socket-40pos-2-54mm-th/dp/2839829)). The 110-87-320 / 110-87-322 / 110-87-324 / 110-87-632 variants exist in Preci-Dip's catalogue but didn't surface as stocked SKUs on Farnell — worth a direct Farnell search before placing the order.

### DIP-22 0.4" socket — the awkward one

The AM93L422 is in a non-standard **0.4"-wide 22-pin DIP**. Turned-pin sockets in that exact width are rare on Farnell. Practical options:

1. **Two Harwin D01-99020-01 20-way SIL strips** (Farnell [177850](https://uk.farnell.com/harwin/d01-99020-01/socket-sil-20way/dp/177850), £1.20 each), cut to 11 pins each, planted in the two rows. This is the cleanest and is *the* standard workaround for odd-width DIPs. Buy enough strips to do both U201 and U202 with spares.
2. **Mill-Max 853-43-022-10-001000** — exists in the Mill-Max catalogue but not Farnell-stocked.

## Mechanical / connectors

| Ref(s) | Part | Farnell |
|---|---|---|
| J104, J601 | USB-C 16-way THT receptacle **USB4085-GF-A** | [2924867](https://uk.farnell.com/gct-global-connector-technology/usb4085-gf-a/usb-connector-2-0-type-c-rcpt/dp/2924867) |
| J106, J107 | 3.81mm 2-way terminal block — schematic specifies Metz Connect Type 086 RT034 02HBLC; not surfaced on Farnell, **Phoenix Contact 1827127** (Farnell [3704993](https://uk.farnell.com/phoenix-contact/1827127/terminal-block-pluggable-2pos/dp/3704993)) is a pin-compatible 3.81mm 2-way pluggable substitute. |
| J111 | DC barrel jack **DCJ200-10-A-K1-K** | [2673246](https://uk.farnell.com/gct-global-connector-technology/dcj200-10-a-k1-k/dc-power-jack-5a-20vdc-black/dp/2673246) |
| J401 | 2×20 IDC shrouded box header **T821140A1S100CEU** | [2215314](https://uk.farnell.com/amphenol/t821140a1s100ceu/header-vertical-2-54mm-40way/dp/2215314) |
| J605 | HDMI-A right-angle | [1841357](https://uk.farnell.com/) *(verify)* |
| J110 | 1×16 turned-pin SIL socket | use Harwin D01-99020-01 ([177850](https://uk.farnell.com/harwin/d01-99020-01/socket-sil-20way/dp/177850)) cut to 16 |
| J201, J501 | 2×16 pin header (the *anti-clockwise* in the footprint name is a numbering convention only — any vertical 2×16 header fits) | Harwin M52 or break from 2×40 strip |
| J101/J105/J603/J606 | 1×3 pin header | Harwin M20 series |
| J102/J103/J602/J604/J108/J109 | 1×2 pin header | Harwin M20 series |
| SW101/102/401/601/602 | Tactile switch **B3F-1000** | [176432](https://uk.farnell.com/omron/b3f-1000/switch-spno-0-05a-24v-tht-0-98n/dp/176432) |
| Y101 | 32.768 kHz radial cylinder crystal **LFXTAL002997** (IQD) | [9712887](https://uk.farnell.com/iqd-frequency-products/lfxtal002997/crystal-32-768000khz/dp/9712887) |

## Passives — buy by category

The schematic uses **0207 axial resistors** (P10.16mm horizontal, 0.6W metal-film) and **disc ceramic / radial electrolytic** capacitors. No part-by-part SKU is needed — pick one product range and order by value.

- **Resistors (0207 metal-film 1% 0.6W, axial)**: Vishay **MRS25** series, P10.16mm, any value. Farnell stocks the entire MRS25 range from ~£0.06/unit at qty 10. Values needed: 47R (×3), 50R (×3 — note the BOM uses uncommon 50R; use 49R9 or 51R), 100R (×2), 220R (×5), 330R (×8), 0R5 (×3), 1k0 (×3), 2k0 (×3), 3k3 (×7), 4k0 (×3), 5k1 (×4), 8k0 (×3), 10k (×10), 33k (×1), 100k (×4).
- **Disc ceramic 100nF 50V P2.50mm**: any THT 0.1µF/50V ceramic; e.g. Murata DE-series, ~£0.18.
- **Radial aluminium electrolytics D8.0/P2.50mm**: Panasonic ECA-1H series at 50V — 1µF, 10µF, 47µF as needed.
- **The 4.7µF disc** (C407) is unusual — use a leaded MLCC 4.7µF/50V X7R 5mm pitch (Murata RDER72E475K2K0H03B / Farnell 2611844, ~£0.55) instead of a disc.
- **SIP5 10kΩ bussed resistor network** (RN201/RN202): Bourns **4605M-101-103LF** ([1768400](https://uk.farnell.com/bourns/4605m-101-103lf/resistor-bus-res-n-w-4-10kohm/dp/1768400)).
- **4×1206 270Ω SMD isolated array** (RN601/RN602): Bourns **CAT16-271J4LF** (verify suffix — same family as the confirmed CAT16-103J4LF / 1770124).

## Modules — buy direct

| Ref | Part | Source |
|---|---|---|
| A101, A601 | Pimoroni PGA2350 (×2) | [pimoroni.com/products/pga2350](https://shop.pimoroni.com/products/pga2350) — £19.50 each. Not stocked by Farnell. The Pi Hut also carries them. |

## Test points & solder jumpers

Test points (`TP*`) are wire-loop pads — no BOM part. Solder jumpers (`JP*`) are exposed copper pads — no BOM part.

## Order-quantity rule of thumb

For a single board build, single-quantity Farnell pricing is fine. For 5 boards + 2 spares per line:

- 4× MOSFETs, 4× SRAM, 4× ATF22V10, 7× DIP-24 sockets etc. — multiply by 7 (5 boards × line + 2 spares).
- For passives, the 100-piece tubes are cheaper per unit and avoid re-ordering for the 0207 metal-film resistors.

## What I didn't verify

- All "verify suffix" SKUs — the search returned the family but not a specific stocked variant.
- HDMI receptacle (J605) Farnell SKU — search returned the part family; the exact 10029449-001RLF SKU needs a direct Farnell catalogue check.
- Metz Connect 2-way terminal block — exact Type 086 RT034 02HBLC SKU not surfaced; Phoenix Contact 1827127 is offered as a pin-compatible alternative.
- Prices: these are tier-1 (qty 1) snippets from search results, not confirmed cart totals. **Always re-check at the Farnell cart before ordering.**

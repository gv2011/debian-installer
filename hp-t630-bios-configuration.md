# BIOS configuration of the HP t630 thin client

These settings let an HP t630 start from a USB stick. They are needed once for
each target system of this type. The terms "user", "target system" and "installer image" are
defined in [README.md](README.md#participants).

**Status:** first version. The menu paths are taken from the
[HP t630 Troubleshooting Guide](https://content.etilize.com/Additional-pdf3/1080133624.pdf)
and have not all been confirmed on a device.

## Steps

1. The user connects a monitor, a keyboard and a network cable to the target
   system. The USB stick stays unplugged.
2. The user switches the target system on (boot 1) and presses **F10**
   repeatedly. The BIOS setup opens.
3. If the BIOS setup is not in English, the user presses **F8**, selects English
   and presses Enter.
4. The user changes these settings:

   | Menu path                            | Setting                  | Value                                     |
   |--------------------------------------|--------------------------|-------------------------------------------|
   | Security > Secure Boot Configuration | Legacy Support           | Disabled                                  |
   | Security > Secure Boot Configuration | Secure Boot              | Disabled                                  |
   | Storage > Boot Order                 | Order of the EFI sources | USB devices come before the internal disk |

5. The user inserts the USB stick into an **external** USB port.
6. The user selects **File > Save Changes and Exit**. **The target system then
   starts the Debian installer from the USB stick** (boot 2). **The Debian
   installer erases the internal disk without asking.** If the BIOS asks for a
   number to confirm a change, the text on the monitor says which number.

The later boots are described in [boots-and-phases.md](boots-and-phases.md).

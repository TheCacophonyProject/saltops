/boot/firmware/config.txt:
   file.managed:
     - source: salt://tc2/basics/config.txt

/etc/modules-load.d/i2c-module:
   file.managed:
     - source: salt://tc2/basics/i2c-module


/etc/systemd/journald.conf:
   file.managed:
     - source: salt://tc2/basics/journald.conf

/boot/firmware/cmdline.txt:
   file.replace:
      - pattern: "^(.(?!.*spidev.bufsiz).*)"
      - repl: "\\1 spidev.bufsiz=65536"

# Reduce kernel console output during boot to speed it up.
cmdline_quiet_boot:
   file.replace:
      - name: /boot/firmware/cmdline.txt
      - pattern: "^(.(?!.*loglevel=3).*)"
      - repl: "\\1 quiet loglevel=3"

i2c-tools:
  pkg.installed: []

/etc/sysctl.d/97-cacophony.conf:
  file.managed:
    - source: salt://tc2/basics/97-cacophony.conf
    -  mode: 644

/usr/bin/new-image-tidy.sh:
  file.managed:
    - source: salt://tc2/basics/new-image-tidy.sh
    - mode: 755
    - user: root
    - group: root

## TODO Remove all packages that are not needed.

## Disable automatic updates.
disable_apt_daily_timer:
  service.dead:
    - name: apt-daily.timer
    - enable: False

disable_apt_daily_upgrade_timer:
  service.dead:
    - name: apt-daily-upgrade.timer
    - enable: False

manage_swapfile:
  file.managed:
    - name: /etc/dphys-swapfile
    - source: salt://tc2/basics/dphys-swapfile
    - mode: 0644
    - user: root
    - group: root

set_swappiness:
  file.managed:
    - name: /etc/sysctl.d/99-swap.conf
    - source: salt://tc2/basics/99-swap.conf
    - mode: 0644
    - user: root
    - group: root

restart_swap_service:
  cmd.run:
    - name: |
        /sbin/dphys-swapfile swapoff
        /sbin/dphys-swapfile setup
        /sbin/dphys-swapfile swapon
    - onchanges:
      - file: manage_swapfile

/etc/apt/apt.conf.d/99-allow-downgrades:
  file.managed:
    - source: salt://tc2/basics/99-allow-downgrades
    - mode: 0644

# Nothing on a TC2 uses ifupdown or NFS. NetworkManager does the wifi (driven by
# rpi-net-manager) and the USB modem's usb0, and none of the Cacophony software
# calls ifup. They only cost CPU at boot: networking.service runs ifupdown's hook
# scripts, 80-ifupdown.rules runs `ifup --allow=hotplug` for each network device, and
# 99-nfs.rules runs nfsrahead, which always fails, for each block device.
# console-setup's udev rules set the font and UTF-8 mode of each virtual console, for the
# HDMI console, which nobody uses.
# The eth0 config was only for debugging with a laptop plugged in.
/etc/network/interfaces.d/eth0:
  file.absent

ifupdown-and-nfs-purged:
  pkg.purged:
    - pkgs:
      - ifupdown
      - nfs-common
      - console-setup
      - console-setup-linux
      # Nobody reads a manpage on a TC2, and man-db has a dpkg trigger that rebuilds
      # its index whenever a package that installs a manpage is installed, such as
      # salt's updates of the Cacophony packages.
      - man-db
      - manpages
      - manpages-dev
      - groff-base

# logrotate.timer is Persistent, so it runs at boot to catch up on a missed day, with
# the rest of the system starting. Run it once the system has been up a while instead,
# and then daily.
/etc/systemd/system/logrotate.timer.d/tc2.conf:
  file.managed:
    - source: salt://tc2/basics/logrotate-timer.conf
    - makedirs: True
    - mode: 644

logrotate-timer-reload:
  cmd.wait:
    - name: "systemctl daemon-reload && systemctl try-restart logrotate.timer"
    - watch:
      - file: /etc/systemd/system/logrotate.timer.d/tc2.conf

# The CPU boots at 1 GHz (arm_freq and initial_turbo in config.txt) to speed up the boot, then is held
# to the 600 MHz the TC2 has always run at.
/etc/systemd/system/tc2-cpu-cap.service:
  file.managed:
    - source: salt://tc2/basics/tc2-cpu-cap.service
    - mode: 644

/etc/systemd/system/tc2-cpu-cap.timer:
  file.managed:
    - source: salt://tc2/basics/tc2-cpu-cap.timer
    - mode: 644

tc2-cpu-cap-timer:
  cmd.wait:
    - name: "systemctl daemon-reload && systemctl enable tc2-cpu-cap.timer"
    - watch:
      - file: /etc/systemd/system/tc2-cpu-cap.service
      - file: /etc/systemd/system/tc2-cpu-cap.timer

git:
  pkg.installed: []

/etc/dbus-1/system.d/org.cacophony.thermalrecorder.conf:
   file.managed:
     - source: salt://tc2/thermal-recorder-py/org.cacophony.thermalrecorder.conf

/etc/systemd/system/thermal-recorder-py.service:
   file.managed:
     - source: salt://tc2/thermal-recorder-py/thermal-recorder-py.service

/etc/systemd/system/thermal-classifier.service:
   file.managed:
     - source: salt://tc2/thermal-recorder-py/thermal-classifier.service

/etc/systemd/system/thermal-postprocess.service:
   file.managed:
     - source: salt://tc2/thermal-recorder-py/thermal-postprocess.service

/etc/systemd/system/thermal-dbuslistener.service:
   file.managed:
     - source: salt://tc2/thermal-recorder-py/thermal-dbuslistener.service

classifier-eqs:
  pkg.installed:
    - pkgs:
      - python3-opencv
      - libglib2.0-dev
      - libgirepository1.0-dev
      - libcairo2
      - libcairo2-dev
      - python3-dbus
      - python3-venv
      - gcc
      - pkg-config
      - python3-dev
      - gir1.2-gtk-3.0
      - libdbus-glib-1-dev
      - libdbus-1-dev
      - ffmpeg
      - python3-virtualenv
    

classifier-env:
  virtualenv.managed:
    - name:  /home/pi/.venv/classifier


thermal-classifier-service:
  service.dead:
    - name: thermal-classifier
    - enable: False

thermal-postprocess-service:
  service.dead:
    - name: thermal-postprocess
    - enable: False



thermal-recorder-service:
  service.dead:
    - name: thermal-recorder
    - enable: False

classifier-pipeline-pip:
  cacophony.pkg_installed_from_pypi:
    - name: classifier-pipeline
    - version: "0.0.80"
    - venv: /home/pi/.venv/classifier/bin/

/usr/bin/download-model:
  file.managed:
    - source: salt://tc2/thermal-recorder-py/download-model
    - mode: 755

# When updating the version make sure to update the hash also.
'download-model pi-v1.1 model.tar tflite 00a8df53f531133d233a70d0a1dfc21cfcddc57bd2d1abbd739c974376f0cd12':
  cmd.run

'download-model rf-fp-v0.5 forestmodel.tar rf-fp-model 0bdef1c9b7cc6c9ff96c07683127ab3d494277307d69293ffca0867b918ca399':
  cmd.run

thermal-recorder-py-service:
  service.running:
    - name: thermal-recorder-py
    - enable: True

# Medium power wake profile: on a boot of a device set to medium power, NetworkManager, and so
# everything after network.target, waits until thermal-recorder-py releases it (its first
# prediction, or it has nothing to classify) or 30s of uptime, so the classifier gets the CPU while
# the Pi boots for a recording. Needs a classifier-pipeline that creates /run/tc2/wake-hold-release
# (mediumpower/wakehold.py), else every medium power boot waits the full 30s. See the script.
/usr/bin/tc2-wake-profile-hold:
  file.managed:
    - source: salt://tc2/thermal-recorder-py/tc2-wake-profile-hold
    - mode: 755

tc2-wake-profile-dropin:
  file.managed:
    - name: /etc/systemd/system/NetworkManager.service.d/tc2-wake-profile.conf
    - source: salt://tc2/thermal-recorder-py/tc2-wake-profile.conf
    - makedirs: True
    - mode: 644

tc2-wake-profile-daemon-reload:
  cmd.wait:
    - name: "systemctl daemon-reload"
    - watch:
      - tc2-wake-profile-dropin

/var/spool/cptv/test-recordings/:
  file.recurse:
    - source: salt://tc2/cptv-files
    - user: root
    - group: root
    - dir_mode: '0755'
    - file_mode: '0644'
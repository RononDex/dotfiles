# ATLANTIS-Server SMART monitoring

The latest SMART report is saved to `/var/log/smart-weekly.log` every Sunday
at 09:00 server time. `smartd` checks drives throughout the week and sends
warnings through DMA to the existing RAID alert address. Short and extended
self-tests keep their daily and Saturday schedules, respectively.

## Apply on an existing server

From the repository root on ATLANTIS-Server:

```sh
sudo xbps-install -y smartmontools dma s-nail
sudo install -Dm 644 profiles/ATLANTIS-Server/overrides/smartd/smartd.conf /etc/smartd/smartd.conf
sudo install -Dm 755 profiles/ATLANTIS-Server/overrides/smartd/smart-report /usr/local/sbin/smart-report
test -L /var/service/smartd || sudo ln -s /etc/sv/smartd /var/service/
sudo sv restart smartd
sudo crontab -e
```

Add the `smart-report` line from [defaultRootCronCfg](overrides/defaultRootCronCfg)
to the existing root crontab.

Run `sudo /usr/local/sbin/smart-report` to confirm all expected physical
drives appear. To verify email delivery using the existing DMA relay
configuration and `/etc/dma/auth.conf`, send a test and check the inbox:

```sh
printf '%s\n' 'Test of SMART alert delivery.' |
  sudo /usr/bin/s-nail -s 'ATLANTIS-Server SMART test' mdadm-server.enhance304@simplelogin.com
```

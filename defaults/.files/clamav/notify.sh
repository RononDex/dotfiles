#!/bin/bash
ALERT="Signature detected by clamav: $CLAM_VIRUSEVENT_VIRUSNAME in $CLAM_VIRUSEVENT_FILENAME"

# Send an alert to all graphical users.
for ADDRESS in /run/user/*; do
	USERID=${ADDRESS#/run/user/}
	DBUS_SESSION_BUS_ADDRESS="unix:path=$ADDRESS/bus" \
		/usr/bin/sudo -u "#$USERID" /usr/bin/notify-send -u critical -i dialog-warning "Virus found!" "$ALERT"
done

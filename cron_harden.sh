VERSION=1.0
chown root:root /etc/crontab
chmod u-x,og-rwx /etc/crontab

for i in `echo cron.hourly cron.daily cron.weekly cron.monthly cron.d`
do
        echo "hardening $i"
        chown root:root /etc/$i/
        chmod og-rxw /etc/$i/
done
rm -f /etc/cron.deny
touch /etc/cron.allow
chown root:root /etc/cron.allow
chmod u-x,og-rwx /etc/cron.allow
for i in `ls /var/spool/cron`
do
        echo "Adding $i to cron.allow"
        echo $i >>/etc/cron.allow
done
rm -f /etc/at.deny
touch /etc/at.allow
chown root:root /etc/cron.allow
chmod u-x,og-rwx /etc/cron.allow
rm -f /etc/at.deny
touch /etc/at.allow
chown root:root /etc/at.allow
chmod u-x,og-rwx /etc/at.allow

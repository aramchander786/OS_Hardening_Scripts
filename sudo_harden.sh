VERSION=1.0
# Defaults specification
#Defaults logfile ="/var/log/sudo.log"

grep ^"Defaults logfile" /etc/sudoers
if [ $? != 0 ]
then
        echo "adding Defaults logfile =/var/log/sudo.log"
        sed -i "s/^# Defaults specification/# Defaults specification\nDefaults logfile =\"\/var\/log\/sudo.log\"/" /etc/sudoers
fi

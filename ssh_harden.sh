VERSION="2.6"
if [ -f /etc/oracle-release ]
then
        RF="oracle-release"
else
        RF="redhat-release"
fi
case `cat /etc/$RF` in
*7\.[0-5]*)
        V=7l
;;
*7\.[6-9]*)
        V=7
;;
*6\.10*)
        V=6
;;
*6\.[0-4]*)
        V=6l
;;
*6\.[5-9]*)
        V=6
;;
*5.[0-9]*)
        V=5
;;
*8.[0-9]*)
        V=8
;;
esac

VERSION=$VERSION"-"$V
echo $RF $V
case $V in
5|"")
        echo "Not configured for Redhat/centos/oracle 5"
        exit 0
;;
6l)
CIPHERS="Ciphers aes128-ctr,aes192-ctr,aes256-ctr"
#MACS="MACs hmac-sha2-256,hmac-sha2-512"
#KEYS="KexAlgorithms ecdh-sha2-nistp256,ecdh-sha2-nistp384,ecdh-sha2-nistp521,diffie-hellman-group-exchange-sha256"
;;
6)
CIPHERS="Ciphers aes128-ctr,aes192-ctr,aes256-ctr"
MACS="MACs hmac-sha2-256,hmac-sha2-512"
KEYS="KexAlgorithms ecdh-sha2-nistp256,ecdh-sha2-nistp384,ecdh-sha2-nistp521,diffie-hellman-group-exchange-sha256"
;;
7l)
CIPHERS="Ciphers aes128-ctr,aes192-ctr,aes256-ctr"
MACS="MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,hmac-sha2-512,hmac-sha2-256"
KEYS="KexAlgorithms ecdh-sha2-nistp521,ecdh-sha2-nistp384,ecdh-sha2-nistp256,diffie-hellman-group-exchange-sha256"
;;
7|8)
CIPHERS="Ciphers aes128-ctr,aes192-ctr,aes256-ctr"
MACS="MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,hmac-sha2-512,hmac-sha2-256"
KEYS="KexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org,ecdh-sha2-nistp521,ecdh-sha2-nistp384,ecdh-sha2-nistp256,diffie-hellman-group-exchange-sha256"

;;
esac


if [ -f /etc/ssh/sshd_config.harden"-"$VERSION ]
then
        echo "Already run"
        exit 0
fi
rm -f /etc/ssh/sshd_config.harden*

cp /etc/ssh/sshd_config /etc/ssh/sshd_config.harden"-"$VERSION
############################################################################
grep ^Protocol /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        grep ^"Protocol 2" /etc/ssh/sshd_config >/dev/null
        if [ $? != 0 ]
        then
                echo "Changing to protocol 2"
                sed -i "s/^Protocol .*/Protocol 2/" /etc/ssh/sshd_config
        else
                echo "Already Protocol 2"
        fi
else
        grep "#RekeyLimit default none" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                echo "Adding protocol 2"
                sed -i "s/^#RekeyLimit default.*/#RekeyLimit default none\nProtocol 2/" /etc/ssh/sshd_config
                RESTART=1
        else
                echo "achor point #RekeyLimit default none not found"
        fi
fi
############################################################################
grep ^"Ciphers" /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        grep ^"$CIPHERS" /etc/ssh/sshd_config >/dev/null
        if [ $? != 0 ]
        then
                echo "Changing to Ciphers $CIPHERS"
                sed -i "s/^Ciphers .*/$CIPHERS/" /etc/ssh/sshd_config
        else
                echo "Already Ciphers $CIPHERS"
        fi
else
        grep ^"Protocol 2" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                echo "Adding Ciphers $CIPHERS"
                sed -i "s/^Protocol 2/Protocol 2\n$CIPHERS/" /etc/ssh/sshd_config
                RESTART=1
        else
                echo "achor point Protocol 2 none not found"
        fi
fi
############################################################################
case $MACS in
"")
        echo "Not setting MACS"
;;
*)
        grep ^"MACs" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                grep ^"$MACS" /etc/ssh/sshd_config >/dev/null
                if [ $? != 0 ]
                then
                        echo "Changing to $MACS"
                        sed -i "s/^MACs .*/$MACS/" /etc/ssh/sshd_config
                else
                        echo "Already $MACS"
                fi
        else
                grep ^"$CIPHERS" /etc/ssh/sshd_config >/dev/null
                if [ $? -eq 0 ]
                then
                        echo "Adding $MACS"
                        sed -i "s/^$CIPHERS/$CIPHERS\n$MACS/" /etc/ssh/sshd_config
                        RESTART=1
                else
                        echo "achor point CIPHERS "not found
                fi
        fi
;;
esac
############################################################################
case $KEYS in
"")
        echo "Not setting KEX"
;;
*)
        grep ^"KexAlgorithms" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                grep ^"$KEYS" /etc/ssh/sshd_config >/dev/null
                if [ $? != 0 ]
                then
                        echo "Changing to $KEYS"
                        sed -i "s/^KexAlgorithms .*/$KEYS/" /etc/ssh/sshd_config
                else
                        echo "Already KexAlgorithms $KEYS"
                fi
        else
                grep ^"$CIPHERS" /etc/ssh/sshd_config >/dev/null
                if [ $? -eq 0 ]
                then
                        echo "Adding $KEYS"
                        sed -i "s/^$CIPHERS/$CIPHERS\n$KEYS/" /etc/ssh/sshd_config
                        RESTART=1
                else
                        echo "achor point $CIPHERS not found"
                fi
        fi
;;
esac
############################################################################
sed -i "s/^#MaxAuthTries/MaxAuthTries/" /etc/ssh/sshd_config
grep ^"MaxAuthTries " /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        grep ^"MaxAuthTries 4" /etc/ssh/sshd_config >/dev/null
        if [ $? != 0 ]
        then
                echo "Changing to MaxAuthTries 4"
                sed -i "s/^MaxAuthTries .*/MaxAuthTries 4/" /etc/ssh/sshd_config
        else
                echo "Already MaxAuthTries 4"
        fi
else
        grep ^"$MACS" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                echo "Adding MaxAuthTries 4"
                sed -i "s/$MACS/$MACS\nMaxAuthTries 4/" /etc/ssh/sshd_config
                RESTART=1
        else
                echo "achor point $MACS not found"
        fi
fi
############################################################################
grep ^"DenyGroups " /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        grep ^"DenyGroups wheel" /etc/ssh/sshd_config >/dev/null
        if [ $? != 0 ]
        then
                echo "Changing to DenyGroups wheel"
                sed -i "s/^"DenyGroups .*/"DenyGroups wheel/" /etc/ssh/sshd_config
        else
                echo "Already DenyGroups wheel"
        fi
else
        grep ^"MaxAuthTries 4" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                echo "Adding DenyGroups wheel"
                sed -i "s/^MaxAuthTries 4/MaxAuthTries 4\nDenyGroups wheel/" /etc/ssh/sshd_config
        else
                echo "achor point MaxAuthTries 4 not found"
        fi
fi
############################################################################
sed -i "s/^#"MaxStartups/"MaxStartups/" /etc/ssh/sshd_config
grep ^"MaxStartups " /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        grep ^"MaxStartups 10:30:60" /etc/ssh/sshd_config >/dev/null
        if [ $? != 0 ]
        then
                echo "Changing to MaxStartups 10:30:60"
                sed -i "s/^MaxStartups .*/MaxStartups 10:30:60/" /etc/ssh/sshd_config
        else
                echo "Already MaxStartups 10:30:60"
        fi
else
        grep ^"MaxAuthTries 4" /etc/ssh/sshd_config >/dev/null
        if [ $? -eq 0 ]
        then
                echo "Adding MaxStartups 10:30:60"
                sed -i "s/^MaxAuthTries 4/MaxAuthTries 4\nMaxStartups 10:30:60/" /etc/ssh/sshd_config
        else
                echo "achor point MaxAuthTries 4 not found"
        fi
fi
############################################################################
sed -i "s/^#LogLevel/LogLevel/" /etc/ssh/sshd_config
echo "Setting Loglevel"
grep ^"LogLevel INFO" /etc/ssh/sshd_config >/dev/null
if [ $? -eq 0 ]
then
        echo "Logging info"
else
        echo "Changing Loglevel to INFO "
        sed -i "s/^LogLevel .*/LogLevel INFO/" /etc/ssh/sshd_config
fi

############################################################################
echo "IgnoreRhosts"
sed -i "s/^#IgnoreRhosts/IgnoreRhosts/" /etc/ssh/sshd_config
echo "HostbasedAuthentication"
sed -i "s/^#HostbasedAuthentication/HostbasedAuthentication/" /etc/ssh/sshd_config
echo "PermitEmptyPasswords"
sed -i "s/^#PermitEmptyPasswords/PermitEmptyPasswords/" /etc/ssh/sshd_config
echo "PermitUserEnvironment"
sed -i "s/^#PermitUserEnvironment/PermitUserEnvironment/" /etc/ssh/sshd_config
echo "LoginGraceTime"
sed -i "s/^#LoginGrace.*/LoginGraceTime 60/" /etc/ssh/sshd_config
sed -i "s/^LoginGrace.*/LoginGraceTime 60/" /etc/ssh/sshd_config
echo "ClientAliveInterval"
sed -i "s/^#ClientAliveInterval 0/ClientAliveInterval 900/" /etc/ssh/sshd_config
echo "ClientAliveCountMax"
sed -i "s/^#ClientAliveCountMax 3/ClientAliveCountMax 0/" /etc/ssh/sshd_config
############################################################################
if [ ! -f /etc/issue.net.noupdate ]
then
        DOMAIN=`cat /etc/samba/smb.conf| grep -i workgroup| grep -v ^#| grep -v ^";" | cut -f2 -d= | tr -d ' '`
        LEN=`echo ${#DOMAIN}`
        CHARS=`expr 50 - $LEN `
        LEFT=`expr $CHARS / 2 `
        LEN2=`expr $LEFT \* 2 `
        if [ $LEN2 -ne 50 ]
        then
                RIGHT=`expr $LEFT + 1 `
        else
                RIGHT=$LEFT
        fi

        C=0
        SC='\*'
        while true
        do
                C=$((C+1))
                STRING=$STRING$SC
                if [ $C -gt $LEFT ]
                then
                        break
                fi
        done
        STRING=$STRING" "$DOMAIN" "
        C=0
        while true
        do
                C=$((C+1))
                STRING=$STRING$SC
                if [ $C -gt $RIGHT ]
                then
                        break
                fi
        done
        >/etc/issue.net
        echo "******************************************************" >>/etc/issue.net
        echo "*                                                    *" >>/etc/issue.net
        echo "*                                                    *" >>/etc/issue.net
        echo "* Unauthorized access to this machine is prohibited! *" >>/etc/issue.net
        echo "* Your actions are monitored, and can be recorded.   *" >>/etc/issue.net
        echo "*                                                    *" >>/etc/issue.net
        echo $STRING  | tr -d '\\' >>/etc/issue.net
fi
sed -i "s/^#Banner/Banner/" /etc/ssh/sshd_config
sed -i "s/^Banner.*/Banner \/etc\/issue.net/" /etc/ssh/sshd_config

case $RESTART in
1)
        echo "Restarting sshd"
        if [ -f /etc/init.d/sshd ]
        then
                /etc/init.d/sshd restart
        else
                systemctl restart sshd
        fi
;;
esac
# perms
find /etc/ssh -xdev -type f -name 'ssh_host_*_key' -exec chown root:root {} \;

find /etc/ssh -xdev -type f -name 'ssh_host_*_key' -exec chmod u-x,go-rwx {} \;
###########################################
# check sshd is running if not role back
##########################################
ps -ef  | grep "/usr/sbin/sshd" | grep -v grep >/dev/null
if [ $? != 0 ]
then
        echo "Rolling back ssh hardening"
        cp /etc/ssh/sshd_config /etc/ssh/sshd_config.rollback
        cp /etc/ssh/sshd_config.harden$VERSION /etc/ssh/sshd_config
        if [ -f /etc/init.d/sshd ]
        then
                /etc/init.d/sshd start
        else
                systemctl start sshd
        fi
fi
for line in `who | awk '{print $1"@"$2"@"$3}'`
do
        USER=`echo $line | cut -f1 -d'@'`
        TTY=`echo $line | cut -f2 -d'@'`
        DATE=`echo $line | cut -f3 -d'@'`

        case $DATE in
        2020*|2019*|2018*|2021*)
                for i in `ps -ft $TTY | grep -v UID | grep -v grep | awk '{print $2}'`
                do
                        kill -9 $i
                done
        ;;
        esac

done

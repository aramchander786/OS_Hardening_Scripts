VERSION=1.1
grep -w /tmp /etc/fstab
if [ $? != 0 ]
then
        # only create tmp fs on new oracle builds
        if [ -f /etc/oracle-release ]
        then
                lvcreate -L 1G rootvg -n tmp
                mkfs.xfs /dev/rootvg/tmp

                echo "/dev/rootvg/tmp   /tmp          xfs     defaults,rw,nosuid,nodev,noexec,relatime        0 2" >>/etc/fstab
                mount -a
        fi
fi

# original r7 fs is to small in template grow to 700m if it exists
grep rootvg-opt_r7 /etc/fstab >/dev/null
if [ $? -eq 0 ]
then
        /sbin/lvextend -L700M /dev/mapper/rootvg-opt_r7 -r
fi
# original s1 fs is to small in template grow to 700m if it exists
grep rootvg-opt_s1 /etc/fstab >/dev/null
if [ $? -eq 0 ]
then
        /sbin/lvextend -L700M /dev/mapper/rootvg-opt_s1 -r
fi

if [ ! -f  /etc/fstab.$VERSION ]
then
        cp /etc/fstab /etc/fstab.$VERSION
        for FS in `echo /var /var/log /home /tmp`
        do
                ZZ=`grep -w "$FS" /etc/fstab | grep -v "$FS/" |  grep -v ^# `
                if [ $? -eq 0 ]
                then
                        echo $ZZ

                        #/dev/mapper/rootvg-var /var xfs defaults 0 0
                        echo $ZZ | sed  "s/\//\\\\\//g" >/tmp/pk
                        NS=`cat /tmp/pk`

                        echo "Updating /etc/fstab for $FS "
                        FLAG=`echo $NS | cut -f4 -d' '`
                        F1=`echo $NS | cut -f1 -d ' '`
                        F2=`echo $NS | cut -f2 -d ' '`
                        F3=`echo $NS | cut -f3 -d ' '`
                        F5ON=`echo $NS | cut -f5- -d ' '`
                        case $FLAG in
                        defaults)
                                echo "adding nodev,noexec"

                                case $FS in
                                /home*)
                                        NEWFLAG="defaults,rw,nosuid,nodev,noexec,usrquota,grpquota"
                                ;;
                                *)
                                        NEWFLAG="defaults,rw,nosuid,nodev,noexec"
                                ;;
                                esac
                        ;;
                        *)
                                echo "no update to $FS flag "$FLAG
                                NEWFLAG=$FLAG
                        ;;
                        esac
                        echo "sed -i \"s/$F1.*$F2[[:space:]].*$F3.*/$F1 $F2 $F3 $NEWFLAG $F5ON/\" /etc/fstab "
                        sed -i "s/$F1.*$F2[[:space:]].*$F3.*/$F1 $F2 $F3 $NEWFLAG $F5ON/" /etc/fstab
                        mount -o remount $FS $FS
                fi
        done

        if [ ! -f /usr/sbin/aide ]
        then
                echo "Insalling aide"
                yum install  aide -y
                echo "Be patient next step takes a few mins with no output, servers with big disks / lots of files may take a log time"
                /usr/sbin/aide --init
                mv /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz


        fi
        # remove some fs
        for xx in `echo cramfs udf usb-storage`
        do
                if [ ! -f /etc/modprobe.d/$xx.conf ]
                then
                        echo "install $xx /bin/true" >/etc/modprobe.d/$xx.conf
                else
                        sed -i "s/install cramfs.*/install $xx \/bin\/true/" /etc/modprobe.d/$xx.conf
                fi
                /sbin/rmmod $xx
        done
        # file created in v1.0 of code
        rm -f /etc/modprobe.d/cis_usb.conf

        if [ -f /usr/sbin/aide ]
        then
                # add aide to crontab
                crontab -l >/tmp/crontab
                if [ $? -eq 1 ]
                then
                        >/tmp/crontab
                fi
                grep -w aide /tmp/crontab
                if [ $? -eq 1 ]
                then
                        echo "0 5 * * * /usr/sbin/aide --check" >>/tmp/crontab
                        crontab /tmp/crontab
                fi
        fi
fi

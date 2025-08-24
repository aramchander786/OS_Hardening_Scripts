VERSION=1.0

if [ ! -f /etc/login.defs.$ERSION ]
then
        echo "Updating max password age"
        cp /etc/login.defs /etc/login.defs.VERSION
        sed -i "s/PASS_MAX_DAYS.*999.*/PASS_MAX_DAYS 365/" /etc/login.defs
        for i in `grep 999 /etc/shadow |  grep -v root| cut -f1 -d: `
        do
                chage --maxdays 365 $i
        done
        sed -i "s/PASS_MIN_DAYS.*/PASS_MIN_DAYS 7/" /etc/login.defs
        sed -i "s/PASS_WARNN_DAYS.*/PASS_WARNN_DAYS 7/" /etc/login.defs
        useradd -D -f 30
        for i in `cat /etc/passwd |  grep -v root| cut -f1 -d: `
        do
                echo "updateing $i"
                chage --mindays 7 $i
                chage --warndays 7 $i
                chage --inactive 30 $i
        done
fi

#!/bin/sh
# Daily voucher roll generator + per-intern email sender + master backup

ZONE="zone1"
COUNT=50
LENGTH=10
ROLLPASS=$(date +%Y%m%d)
OUTPUT="/root/vouchers_$(date +%Y%m%d).txt"

ADMIN_EMAIL="admin@gmail.com"
RECIPIENTS="intern1@gmail.com intern2@gmail.com intern3@gmail.com"

# Generate vouchers
voucher -c /conf/config.xml -p  $ROLLPASS $COUNT > $OUTPUT

# Send master copy to admin
(
echo "To: $ADMIN_EMAIL"
echo "Subject: Daily Voucher Roll (Full) - $(date +%Y-%m-%d)"
echo
echo "Attached is the full voucher roll for today."
uuencode "$OUTPUT" "vouchers_full_$(date +%Y%m%d).txt"
) | /usr/sbin/sendmail -t

echo "[$(date)] Sent FULL voucher roll to $ADMIN_EMAIL" >> /var/log/voucher_gen.log

NUM_RECIPIENTS=$(echo $RECIPIENTS | wc -w)
PER_PERSON=$((COUNT / NUM_RECIPIENTS))

split -l $PER_PERSON $OUTPUT /root/vouchers_part_

i=1
for FILE in /root/vouchers_part_*; do
    mv "$FILE" "/root/vouchers_${i}.txt"
    i=$((i+1))
done

i=1
for EMAIL in $RECIPIENTS; do
    SUBJECT="Daily Voucher Roll - $(date +%Y-%m-%d)"
    BODY="Hello, here are your vouchers for today. Please use them as needed."
    FILE="/root/vouchers_${i}.txt"

    (
      echo "To: $EMAIL"
      echo "Subject: $SUBJECT"
      echo
      echo "$BODY"
      uuencode "$FILE" "vouchers_$(date +%Y%m%d)_$i.txt"
    ) | /usr/sbin/sendmail -t

    echo "[$(date)] Sent $PER_PERSON vouchers to $EMAIL" >> /var/log/voucher_gen.log
    i=$((i+1))
done

find /root/vouchers_*.txt -mtime +7 -exec rm {} \;

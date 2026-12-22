#!/usr/bin/env bash
# Xoa dung nhung gi setup.sh da tao (doc tu ~/ids.env)
set -uo pipefail
export AWS_DEFAULT_REGION=us-east-1
IDS="$HOME/ids.env"
[ -e "$IDS" ] || { echo "Khong thay $IDS"; exit 1; }
source "$IDS"
read -rp "Xoa toan bo ha tang trong $IDS, ca du lieu RDS? (yes/no) " OK
[ "$OK" = yes ] || exit 0

[ -n "${REDIS:-}" ] && aws elasticache delete-replication-group --replication-group-id $REDIS >/dev/null
[ -n "${RDS:-}" ] && aws rds delete-db-instance --db-instance-identifier $RDS --skip-final-snapshot >/dev/null
[ -n "${EC2:-}" ] && aws ec2 terminate-instances --instance-ids $EC2 >/dev/null
[ -n "${REDIS:-}" ] && aws elasticache wait replication-group-deleted --replication-group-id $REDIS
[ -n "${RDS:-}" ] && aws rds wait db-instance-deleted --db-instance-identifier $RDS
[ -n "${EC2:-}" ] && aws ec2 wait instance-terminated --instance-ids $EC2

# Cho cac card mang (ENI) cua RDS/Redis duoc giai phong, neu khong se loi DependencyViolation
if [ -n "${VPC:-}" ]; then
  for i in $(seq 1 30); do
    n=$(aws ec2 describe-network-interfaces --filters Name=vpc-id,Values=$VPC --query 'length(NetworkInterfaces)' --output text)
    [ "$n" = 0 ] && break
    echo "Con $n card mang trong VPC, doi them 10 giay..."; sleep 10
  done
fi

[ -n "${CACHESUBNET:-}" ] && aws elasticache delete-cache-subnet-group --cache-subnet-group-name $CACHESUBNET
[ -n "${DBSUBNET:-}" ] && aws rds delete-db-subnet-group --db-subnet-group-name $DBSUBNET
for g in ${SG_REDIS:-} ${SG_DB:-} ${SG_APP:-}; do aws ec2 delete-security-group --group-id $g; done
for s in ${PUB:-} ${PRIV1:-} ${PRIV2:-}; do aws ec2 delete-subnet --subnet-id $s; done
[ -n "${RTB:-}" ] && aws ec2 delete-route-table --route-table-id $RTB
if [ -n "${IGW:-}" ]; then
  aws ec2 detach-internet-gateway --internet-gateway-id $IGW --vpc-id $VPC
  aws ec2 delete-internet-gateway --internet-gateway-id $IGW
fi
if [ -n "${VPC:-}" ] && aws ec2 delete-vpc --vpc-id $VPC; then
  mv "$IDS" "$IDS.done"
  echo "Da xoa xong."
else
  echo "Con tai nguyen chua xoa duoc, xem loi o tren roi chay lai."
fi

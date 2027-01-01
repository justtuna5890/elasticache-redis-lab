#!/usr/bin/env bash
# Chạy trong AWS CloudShell (us-east-1): OWNER=24110370 bash setup.sh
set -euo pipefail
export AWS_DEFAULT_REGION=us-east-1
OWNER="${OWNER:?Hay dat OWNER, vi du OWNER=24110370}"
PROJECT=elasticache-lab   # gia tri tag Project
NAME="${NAME:-elasticache-ui}"   # tien to ten tai nguyen; doi neu trung ten con lai
IDS="$HOME/ids.env"
[ -e "$IDS" ] && { echo "Da co $IDS. Chay cleanup.sh truoc."; exit 1; }
read -rsp "Mat khau RDS (it nhat 8 ky tu, khong dung / @ \" khoang trang): " DB_PASSWORD; echo

save() { echo "$1=$2" >> "$IDS"; echo "$1=$2"; }
tag() { aws ec2 create-tags --resources "$@" --tags Key=Project,Value=$PROJECT Key=Owner,Value=$OWNER; }
TAGS="Key=Project,Value=$PROJECT Key=Owner,Value=$OWNER"

VPC=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --query Vpc.VpcId --output text); save VPC $VPC; tag $VPC
aws ec2 modify-vpc-attribute --vpc-id $VPC --enable-dns-hostnames

subnet() { aws ec2 create-subnet --vpc-id $VPC --cidr-block "$1" --availability-zone "$2" --query Subnet.SubnetId --output text; }
PUB=$(subnet 10.0.1.0/24 us-east-1a); save PUB $PUB; tag $PUB
PRIV1=$(subnet 10.0.2.0/24 us-east-1a); save PRIV1 $PRIV1; tag $PRIV1
PRIV2=$(subnet 10.0.3.0/24 us-east-1b); save PRIV2 $PRIV2; tag $PRIV2

IGW=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text); save IGW $IGW; tag $IGW
aws ec2 attach-internet-gateway --internet-gateway-id $IGW --vpc-id $VPC
RTB=$(aws ec2 create-route-table --vpc-id $VPC --query RouteTable.RouteTableId --output text); save RTB $RTB; tag $RTB
aws ec2 create-route --route-table-id $RTB --destination-cidr-block 0.0.0.0/0 --gateway-id $IGW >/dev/null
aws ec2 associate-route-table --route-table-id $RTB --subnet-id $PUB >/dev/null

sg() { aws ec2 create-security-group --group-name "$NAME-$1" --description "$1" --vpc-id $VPC --query GroupId --output text; }
SG_APP=$(sg app); save SG_APP $SG_APP; tag $SG_APP
SG_DB=$(sg db); save SG_DB $SG_DB; tag $SG_DB
SG_REDIS=$(sg redis); save SG_REDIS $SG_REDIS; tag $SG_REDIS
aws ec2 authorize-security-group-ingress --group-id $SG_DB --protocol tcp --port 5432 --source-group $SG_APP >/dev/null
aws ec2 authorize-security-group-ingress --group-id $SG_REDIS --protocol tcp --port 6379 --source-group $SG_APP >/dev/null

AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
EC2=$(aws ec2 run-instances --image-id $AMI --instance-type t3.micro --subnet-id $PUB \
  --security-group-ids $SG_APP --associate-public-ip-address \
  --iam-instance-profile Name=LabInstanceProfile \
  --query 'Instances[0].InstanceId' --output text)
save EC2 $EC2; tag $EC2
aws ec2 create-tags --resources $EC2 --tags Key=Name,Value=$NAME-app

aws rds create-db-subnet-group --db-subnet-group-name $NAME-db-subnets --db-subnet-group-description $PROJECT \
  --subnet-ids $PRIV1 $PRIV2 --tags $TAGS >/dev/null
save DBSUBNET $NAME-db-subnets
aws rds create-db-instance --db-instance-identifier $NAME-pg --engine postgres \
  --db-instance-class db.t3.micro --allocated-storage 20 --storage-type gp3 --storage-encrypted \
  --db-name shop --master-username appadmin --master-user-password "$DB_PASSWORD" \
  --db-subnet-group-name $NAME-db-subnets --vpc-security-group-ids $SG_DB \
  --no-publicly-accessible --no-multi-az --backup-retention-period 0 --tags $TAGS >/dev/null
save RDS $NAME-pg

aws elasticache create-cache-subnet-group --cache-subnet-group-name $NAME-redis-subnets \
  --cache-subnet-group-description $PROJECT --subnet-ids $PRIV1 $PRIV2 >/dev/null
save CACHESUBNET $NAME-redis-subnets
aws elasticache create-replication-group --replication-group-id $NAME-redis --replication-group-description $PROJECT \
  --engine redis --engine-version 7.1 --cache-node-type cache.t3.micro --num-cache-clusters 1 \
  --no-automatic-failover-enabled --no-multi-az-enabled --at-rest-encryption-enabled --no-transit-encryption-enabled \
  --snapshot-retention-limit 0 --cache-subnet-group-name $NAME-redis-subnets --security-group-ids $SG_REDIS --tags $TAGS >/dev/null
save REDIS $NAME-redis

echo "Cho RDS va Redis san sang (khoang 5-10 phut)..."
aws rds wait db-instance-available --db-instance-identifier $NAME-pg
aws elasticache wait replication-group-available --replication-group-id $NAME-redis

echo "DB_HOST=$(aws rds describe-db-instances --db-instance-identifier $NAME-pg --query 'DBInstances[0].Endpoint.Address' --output text)"
echo "REDIS_HOST=$(aws elasticache describe-replication-groups --replication-group-id $NAME-redis --query 'ReplicationGroups[0].NodeGroups[0].PrimaryEndpoint.Address' --output text)"

@echo off

sqlldr userid=team39_eshwarachari/team39_eshwarachari@//ec2-3-111-0-185.ap-south-1.compute.amazonaws.com:1521/orcl control=er_customer.ctl log=customers.log bad=customers.bad


sqlldr userid=team39_eshwarachari/team39_eshwarachari@//ec2-3-111-0-185.ap-south-1.compute.amazonaws.com:1521/orcl control=er_products.ctl log=products.log bad=products.bad


sqlldr userid=team39_eshwarachari/team39_eshwarachari@//ec2-3-111-0-185.ap-south-1.compute.amazonaws.com:1521/orcl control=er_stores.ctl log=stores.log bad=stores.bad

sqlldr userid=team39_eshwarachari/team39_eshwarachari@//ec2-3-111-0-185.ap-south-1.compute.amazonaws.com:1521/orcl control=er_orders.ctl log=orders.log bad=orders.bad


sqlldr userid=team39_eshwarachari/team39_eshwarachari@//ec2-3-111-0-185.ap-south-1.compute.amazonaws.com:1521/orcl control=return.ctl log=returns.log bad=returns.bad

echo All tables loaded successfully
pause
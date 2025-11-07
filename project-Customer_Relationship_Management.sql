use project_crm

------CUSTOMERS Table--------------------
alter table customer ADD PRIMARY KEY(customer_id)
alter table customer rename to customers
alter table customers AUTO_INCREMENT =101
------------------------------------------

---------EMPLOYEES Table------------------
create table employees(Empid int primary key,Empname varchar(20),Designation varchar(20))
------------------------------------------

-----------LEADS Table---------------------
create table leads(Lead_id int, FOREIGN KEY(Lead_id) REFERENCES customer(customer_id),First_name varchar(20),
Last_name varchar(20),email varchar(30),source varchar(20),Assigned_professional_for_followup varchar(20))
-------------------------------------------

----------OPPURTUNITIES Table----------------
create table oppurtunities(opp_id int PRIMARY KEY, cust_id int,FOREIGN KEY(cust_id)REFERENCES customers(customer_id),
prod_interested_in varchar(25),Deal_value int,assigned_professional int(15),status varchar(15),
estimated_closedate date)
alter table oppurtunities add prod_interested_in varchar(50) after cust_id
alter table oppurtunities add open_date date after status
---------------------------------------------

--------------INTERACTIONS TABLE-----------------
create table interactions(interaction_id int PRIMARY KEY,emp_id int,
FOREIGN KEY(emp_id) REFERENCES employees(Empid), cust_id int,
FOREIGN KEY(cust_id) REFERENCES customers(customer_id),interaction_type varchar(10),
contact char(15),email varchar(30), date_of_interaction date)
-------------------------------------------------

---------PRODUCTS Table--------------------------
create table product(product_id int PRIMARY KEY AUTO_INCREMENT, product_name varchar(20),brand varchar(20),
warehouse_source varchar(5), availability varchar(15))
alter table product AUTO_INCREMENT=10
alter table product rename to products
------------------------------------------------

-------------ORDERS TABLE-----------------------
create table orders(order_id int PRIMARY KEY AUTO_INCREMENT, cust_id int, FOREIGN KEY(cust_id)
REFERENCES customers(customer_id), opp_id int,FOREIGN KEY(opp_id) REFERENCES oppurtunities(opp_id),
sales_professional int, order_date date, delivery_date date, order_value int, status varchar(20))

update orders set status="closed" where order_id in(513,524,545)
update orders set status="closed", sales_professional=217 where order_id in(502,515,521,523)
------------------------------------------------

----------ORDER_DETAILS TABLE--------------------
create table ord_details(ord_id int, FOREIGN KEY(ord_id) REFERENCES orders(order_id),
prod_id int, FOREIGN KEY(prod_id) REFERENCES products(product_id),product_description varchar(50),
quantity int, unit_price int,total_Value int, delivery_date date)
-------------------------------------------------

----------SUPPORT TABLE---------------------------
create table support(support_id int PRIMARY KEY, cust_id int, 
FOREIGN KEY(cust_id)REFERENCES customers(customer_id),
assigned_support_id int, FOREIGN KEY(assigned_support_id) REFERENCES employees(Empid),
status varchar(15), issue varchar(30))
alter table support rename column status to priority
--------------------------------------------------

-------------SCENARIOS-----------------------------

------1----Sales professional & Customer details with highest deal_value from Oppurtunities------
select o.assigned_professional,o.cust_id, o.Deal_value, i.interaction_type,i.date_of_interaction
from oppurtunities as o INNER JOIN interactions as i on  o.assigned_professional=i.emp_id
where o.Deal_value=(select max(Deal_value) from oppurtunities)

------2-----employee details handling more than 3 orders------
select count(*) as no_of_orders, e.Empid, e.Empname from employees as e INNER JOIN
orders as o on e.Empid=o.sales_professional group by e.Empid having count(*)>3

-------3-----customer details whose status from Leads "converted"
select c.First_name, c.Last_name,c.customer_id,l.source,l.status from customer as c INNER JOIN Leads as l 
on c.customer_id=l.Lead_id having l.status="converted"

-------4-----customer details of highest order_value-------------
select  distinct c.*, o.order_value as highest_ord_value from customers as c INNER JOIN orders as o
on c.customer_id=o.cust_id where o.order_value=(select max(order_value) from orders)

-------5------customer, order, product details with status "scheduled for delivery"
select c.First_name, c.Last_name,o.order_id,oo.product_description,o.status
from customers as c INNER JOIN orders as o on c.customer_id=o.cust_id
INNER JOIN ord_details as oo on o.order_id=oo.ord_id where o.status="sch. for delivery"

-------6------
select count(*) as no_of_orders, c.customer_id, c.First_name, c.Last_name,o.status from customers as c
INNER JOIN orders as o on c.customer_id=o.cust_id
group by customer_id having no_of_orders>2

-------7-----customer, order and product details where availability="out of stock"------
select o.cust_id,o.order_id,p.product_name,p.product_id, p.availability from orders as o INNER JOIN
ord_details as oo on o.order_id=oo.ord_id INNER JOIN 
products as p on oo.prod_id=p.product_id where p.availability="out of stock"

-------8------order ids of top 5 order_value------------
select distinct o.order_id,o.order_value from orders as o
INNER JOIN ord_details as oo on o.order_id=oo.ord_id INNER JOIN 
products as p on oo.prod_id=p.product_id
order by o.order_value desc limit 5

-----9------employee details with highest number of closed_orders for incentives------
select count(o.order_id)as closed_orders,e.Empid,e.Empname,e.designation from employees as e INNER JOIN
orders as o on e.Empid=o.sales_professional where o.status="closed"
group by Empid order by closed_orders desc limit 1

-----10-----customer details with more orders for gift distribution---------
select count(o.order_id) as no_of_orders, c.customer_id, c.first_name,c.last_name from customers as c 
INNER JOIN orders as o on c.customer_id=o.cust_id 
group by customer_id order by no_of_orders desc limit 5

-----11------interaction details with all customers--------------------------------
select c.customer_id,c.first_name, count(i.interaction_id) as interaction_count
from customers as c LEFT JOIN interactions as i on c.customer_id=i.cust_id 
GROUP BY c.customer_id ORDER BY interaction_count DESC
------------------------------------------------------------------------------------

-----12-----A trigger to update status in oppurtunities table when associated 
-----------order is closed in orders table------------------------------------------
DELIMITER &&
Create trigger update_status
after update on orders
FOR EACH ROW
Begin
if NEW.status="closed" then
update oppurtunities set status="closed" 
where opp_id=NEW.opp_id;
END IF;
END &&
DELIMITER ; 

update orders set status="closed" where order_id=503;
select * from oppurtunities where opp_id=304
--------------------------------------------------------------------

------13----support details of High priority tickets-------------
select s.support_id,e.Empname,s.priority,s.issue from support as s
INNER JOIN Employees as e on assigned_support_id=e.Empid
where priority="high"
 
------14---employee details who handles most support tickets-----
select count(s.support_id)as no_of_tickets, e.Empid,e.Empname from Employees as e
INNER JOIN support as s on e.Empid=s.assigned_support_id
GROUP BY Empid ORDER by no_of_tickets DESC LIMIT 1

------15----A simple procedure to display open orders' details------------
DELIMITER $$
Create procedure display_open_orders()
BEGIN
select *from orders where status !='closed';
END $$
DELIMITER ;

call display_open_orders;
--------------------------------------------------------------



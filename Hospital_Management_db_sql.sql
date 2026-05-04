-- ============================================================
--  HOSPITAL MANAGEMENT SYSTEM
--  DATCOM Lab – NEU College of Technology
--  National Economics University
-- ============================================================

-- ============================================================
-- SECTION 0: DATABASE SETUP
-- ============================================================
drop database if exists HospitalManagement;
create database HospitalManagement
    character set utf8mb4
    collate utf8mb4_unicode_ci;
use HospitalManagement;

-- ============================================================
-- SECTION 1: TABLE STRUCTURES
-- ============================================================

-- 1.1 Departments
create table Departments (
    DepartmentID int not null auto_increment,
    DepartmentName varchar(100) not null,
    constraint pk_departments primary key (DepartmentID),
    constraint uq_dept_name unique (DepartmentName)
);

-- 1.2 Doctors
create table Doctors (
    DoctorID int not null auto_increment,
    DoctorName varchar(100) not null,
    DepartmentID int not null,
    Specialty varchar(100) not null,
    constraint pk_doctors primary key (DoctorID),
    constraint fk_doctor_dept foreign key (DepartmentID)
        references Departments(DepartmentID)
        on update cascade on delete restrict
);

-- 1.3 Patients
create table Patients (
    PatientID int not null auto_increment,
    PatientName varchar(100) not null,
    DateOfBirth date not null,
    Gender enum('Male', 'Female', 'Other') not null,
    Address varchar(255) not null,
    PhoneNumber varchar(15) not null,
    constraint pk_patients primary key (PatientID),
    constraint uq_patient_phone unique (PhoneNumber)
);

-- 1.4 Appointments
create table Appointments (
    AppointmentID int not null auto_increment,
    DoctorID int not null,
    PatientID int not null,
    AppointmentDate date not null,
    AppointmentTime time not null,
    Status enum('Scheduled', 'Completed', 'Cancelled') not null default 'Scheduled',
    constraint pk_appointments primary key (AppointmentID),
    constraint fk_appt_doctor foreign key (DoctorID)
        references Doctors(DoctorID)
        on update cascade on delete restrict,
    constraint fk_appt_patient foreign key (PatientID)
        references Patients(PatientID)
        on update cascade on delete restrict
);

-- 1.5 Invoices
create table Invoices (
    InvoiceID int not null auto_increment,
    PatientID int not null,
    AppointmentID int null, -- linked appointment (optional)
    InvoiceDate date not null,
    TotalAmount decimal(12,2) not null check (TotalAmount >= 0),
    IsPaid tinyint(1) not null default 0,
    constraint pk_invoices primary key (InvoiceID),
    constraint fk_inv_patient foreign key (PatientID)
        references Patients(PatientID)
        on update cascade on delete restrict,
    constraint fk_inv_appt foreign key (AppointmentID)
        references Appointments(AppointmentID)
        on update cascade on delete set null
);

-- 1.6 Audit log (used by triggers)
create table AuditLog (
    LogID int not null auto_increment,
    TableName varchar(50) not null,
    Action varchar(20) not null,
    RecordID int not null,
    ChangedAt datetime not null default current_timestamp,
    ChangedBy varchar(100) not null default (current_user()),
    Description varchar(500),
    constraint pk_audit primary key (LogID)
);

-- ============================================================
-- SECTION 2: INDEXES
-- ============================================================

create index idx_patients_name on Patients(PatientName);
create index idx_patients_phone on Patients(PhoneNumber);
create index idx_doctors_dept on Doctors(DepartmentID);
create index idx_doctors_specialty on Doctors(Specialty);
create index idx_appt_date on Appointments(AppointmentDate);
create index idx_appt_doctor on Appointments(DoctorID);
create index idx_appt_patient on Appointments(PatientID);
create index idx_invoices_patient on Invoices(PatientID);
create index idx_invoices_date on Invoices(InvoiceDate);
create index idx_invoices_paid on Invoices(IsPaid);

-- ============================================================
-- SECTION 3: SAMPLE DATA
-- ============================================================

-- Departments (10 records)
insert into Departments (DepartmentName) values
    ('Cardiology'),
    ('Neurology'),
    ('Orthopedics'),
    ('Pediatrics'),
    ('Dermatology'),
    ('Oncology'),
    ('Radiology'),
    ('Emergency Medicine'),
    ('Internal Medicine'),
    ('General Surgery');

-- Doctors (10 records)
insert into Doctors (DoctorName, DepartmentID, Specialty) values
    ('Dr. Nguyen Van An', 1, 'Interventional Cardiology'),
    ('Dr. Tran Thi Bich', 2, 'Stroke Neurology'),
    ('Dr. Le Minh Chau', 3, 'Sports Medicine'),
    ('Dr. Pham Thi Dung', 4, 'Neonatal Pediatrics'),
    ('Dr. Hoang Van Em', 5, 'Clinical Dermatology'),
    ('Dr. Vu Thi Phuong', 6, 'Medical Oncology'),
    ('Dr. Do Quoc Hung', 7, 'Diagnostic Radiology'),
    ('Dr. Bui Thi Lan', 8, 'Emergency Medicine'),
    ('Dr. Dinh Van Minh', 9, 'Internal Medicine'),
    ('Dr. Cao Thi Nga', 10, 'Laparoscopic Surgery');

-- Patients (10 records)
insert into Patients (PatientName, DateOfBirth, Gender, Address, PhoneNumber) values
    ('Nguyen Thi Hoa', '1990-03-12', 'Female', '12 Le Loi, Hanoi', '0901234561'),
    ('Tran Van Khanh', '1985-07-25', 'Male', '45 Tran Hung Dao, Hanoi', '0901234562'),
    ('Le Thi Mai', '2000-11-08', 'Female', '78 Ly Thuong Kiet, Hanoi', '0901234563'),
    ('Pham Van Nam', '1975-01-30', 'Male', '23 Nguyen Hue, HCMC', '0901234564'),
    ('Hoang Thi Oanh', '1998-06-14', 'Female', '56 Hai Ba Trung, Hanoi', '0901234565'),
    ('Vu Minh Phuc', '1960-09-22', 'Male', '89 Dien Bien Phu, HCMC', '0901234566'),
    ('Do Thi Quynh', '1992-04-05', 'Female', '34 Nguyen Trai, Hanoi', '0901234567'),
    ('Bui Van Son', '1988-12-19', 'Male', '67 Bach Mai, Hanoi', '0901234568'),
    ('Dinh Thi Thu', '2003-08-03', 'Female', '11 Kim Ma, Hanoi', '0901234569'),
    ('Cao Van Uyen', '1970-05-27', 'Male', '99 Xuan Thuy, Hanoi', '0901234570');

-- Appointments (10 records)
insert into Appointments (DoctorID, PatientID, AppointmentDate, AppointmentTime, Status) values
    (1, 1, '2025-04-10', '08:00:00', 'Completed'),
    (2, 2, '2025-04-11', '09:30:00', 'Completed'),
    (3, 3, '2025-04-12', '10:00:00', 'Completed'),
    (4, 4, '2025-04-13', '11:00:00', 'Scheduled'),
    (5, 5, '2025-04-13', '13:30:00', 'Scheduled'),
    (6, 6, '2025-04-14', '08:30:00', 'Scheduled'),
    (7, 7, '2025-04-14', '14:00:00', 'Cancelled'),
    (8, 8, '2025-04-15', '09:00:00', 'Scheduled'),
    (9, 9, '2025-04-15', '15:30:00', 'Scheduled'),
    (10, 10, '2025-04-16', '10:30:00', 'Scheduled');

-- Invoices (10 records)
insert into Invoices (PatientID, AppointmentID, InvoiceDate, TotalAmount, IsPaid) values
    (1, 1, '2025-04-10', 500000.00, 1),
    (2, 2, '2025-04-11', 750000.00, 1),
    (3, 3, '2025-04-12', 300000.00, 1),
    (4, 4, '2025-04-13', 620000.00, 0),
    (5, 5, '2025-04-13', 480000.00, 0),
    (6, 6, '2025-04-14', 900000.00, 0),
    (7, null, '2025-04-14', 150000.00, 1),
    (8, 8, '2025-04-15', 420000.00, 0),
    (9, 9, '2025-04-15', 550000.00, 0),
    (10, 10, '2025-04-16', 800000.00, 0);

-- ============================================================
-- SECTION 4: VIEWS
-- ============================================================

-- 4.1 Daily appointments with full details
create or replace view vw_DailyAppointments as
select
    a.AppointmentID,
    a.AppointmentDate,
    a.AppointmentTime,
    a.Status,
    p.PatientID,
    p.PatientName,
    p.PhoneNumber,
    d.DoctorID,
    d.DoctorName,
    dep.DepartmentName,
    d.Specialty
from Appointments a
join Patients p on a.PatientID = p.PatientID
join Doctors d on a.DoctorID = d.DoctorID
join Departments dep on d.DepartmentID = dep.DepartmentID
order by a.AppointmentDate, a.AppointmentTime;

-- 4.2 Patient visit history
create or replace view vw_PatientVisitHistory as
select
    p.PatientID,
    p.PatientName,
    count(a.AppointmentID) as TotalVisits,
    sum(case when a.Status = 'Completed' then 1 else 0 end) as CompletedVisits,
    sum(case when a.Status = 'Cancelled' then 1 else 0 end) as CancelledVisits,
    max(a.AppointmentDate) as LastVisitDate
from Patients p
left join Appointments a on p.PatientID = a.PatientID
group by p.PatientID, p.PatientName;

-- 4.3 Financial summary per patient
create or replace view vw_FinancialSummary as
select
    p.PatientID,
    p.PatientName,
    count(i.InvoiceID) as TotalInvoices,
    sum(i.TotalAmount) as TotalBilled,
    sum(case when i.IsPaid = 1 then i.TotalAmount else 0 end) as TotalPaid,
    sum(case when i.IsPaid = 0 then i.TotalAmount else 0 end) as TotalOutstanding
from Patients p
left join Invoices i on p.PatientID = i.PatientID
group by p.PatientID, p.PatientName;

-- 4.4 Doctor workload view
create or replace view vw_DoctorWorkload as
select
    d.DoctorID,
    d.DoctorName,
    dep.DepartmentName,
    count(a.AppointmentID) as TotalAppointments,
    sum(case when a.Status = 'Completed' then 1 else 0 end) as Completed,
    sum(case when a.Status = 'Scheduled' then 1 else 0 end) as Upcoming
from Doctors d
join Departments dep on d.DepartmentID = dep.DepartmentID
left join Appointments a on d.DoctorID = a.DoctorID
group by d.DoctorID, d.DoctorName, dep.DepartmentName;

-- 4.5 Outstanding invoices view
create or replace view vw_OutstandingInvoices as
select
    i.InvoiceID,
    i.InvoiceDate,
    p.PatientID,
    p.PatientName,
    p.PhoneNumber,
    i.TotalAmount,
    datediff(curdate(), i.InvoiceDate) as DaysOverdue
from Invoices i
join Patients p on i.PatientID = p.PatientID
where i.IsPaid = 0
order by DaysOverdue desc;

-- ============================================================
-- SECTION 5: USER-DEFINED FUNCTIONS
-- ============================================================

delimiter $$

-- 5.1 Calculate patient age from DateOfBirth
create function fn_getpatientage(p_dob date)
returns int
deterministic
reads sql data
begin
    return timestampdiff(year, p_dob, curdate());
end$$

-- 5.2 Apply discount based on age (children < 15 → 20%, seniors ≥ 65 → 15%)
create function fn_calculatediscountedamount(
    p_amount decimal(12,2),
    p_dob date
)
returns decimal(12,2)
deterministic
reads sql data
begin
    declare v_age int;
    declare v_rate decimal(5,2);
    set v_age = timestampdiff(year, p_dob, curdate());
    set v_rate = case
        when v_age < 15 then 0.20
        when v_age >= 65 then 0.15
        else 0.00
    end;
    return round(p_amount * (1 - v_rate), 2);
end$$

-- 5.3 Return total revenue for a given month/year
create function fn_monthlyrevenue(
    p_year int,
    p_month int
)
returns decimal(15,2)
deterministic
reads sql data
begin
    declare v_total decimal(15,2);
    select coalesce(sum(TotalAmount), 0)
    into v_total
    from Invoices
    where year(InvoiceDate) = p_year
    and month(InvoiceDate) = p_month
    and IsPaid = 1;
    return v_total;
end$$

-- 5.4 Check doctor availability (returns 1 if slot is free, 0 otherwise)
create function fn_isdoctoravailable(
    p_doctor_id int,
    p_date date,
    p_time time
)
returns tinyint(1)
deterministic
reads sql data
begin
    declare v_count int;
    select count(*)
    into v_count
    from Appointments
    where DoctorID = p_doctor_id
    and AppointmentDate = p_date
    and AppointmentTime = p_time
    and Status <> 'Cancelled';
    return if(v_count = 0, 1, 0);
end$$

delimiter ;

-- ============================================================
-- SECTION 6: STORED PROCEDURES
-- ============================================================

delimiter $$

-- 6.1 Add a new patient
create procedure sp_addpatient(
    in p_name varchar(100),
    in p_dob date,
    in p_gender varchar(10),
    in p_address varchar(255),
    in p_phone varchar(15),
    out p_new_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;
    start transaction;
        insert into Patients (PatientName, DateOfBirth, Gender, Address, PhoneNumber)
        values (p_name, p_dob, p_gender, p_address, p_phone);
        set p_new_id = last_insert_id();
    commit;
end$$

-- 6.2 Schedule a new appointment with availability check
create procedure sp_scheduleappointment(
    in p_doctor_id int,
    in p_patient_id int,
    in p_date date,
    in p_time time,
    out p_appt_id int,
    out p_message varchar(255)
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    if fn_isdoctoravailable(p_doctor_id, p_date, p_time) = 0 then
        set p_appt_id = -1;
        set p_message = 'Time slot is already booked for this doctor.';
    else
        start transaction;
            insert into Appointments (DoctorID, PatientID, AppointmentDate, AppointmentTime, Status)
            values (p_doctor_id, p_patient_id, p_date, p_time, 'Scheduled');
            set p_appt_id = last_insert_id();
            set p_message = 'Appointment scheduled successfully.';
        commit;
    end if;
end$$

-- 6.3 Cancel an appointment
create procedure sp_cancelappointment(
    in p_appt_id int,
    out p_message varchar(255)
)
begin
    declare v_status varchar(20);
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    select Status into v_status from Appointments where AppointmentID = p_appt_id;

    if v_status is null then
        set p_message = 'Appointment not found.';
    elseif v_status = 'Cancelled' then
        set p_message = 'Appointment is already cancelled.';
    else
        start transaction;
            update Appointments set Status = 'Cancelled' where AppointmentID = p_appt_id;
            set p_message = 'Appointment cancelled successfully.';
        commit;
    end if;
end$$

-- 6.4 Generate invoice for an appointment
create procedure sp_generateinvoice(
    in p_patient_id int,
    in p_appt_id int,
    in p_amount decimal(12,2),
    out p_invoice_id int,
    out p_final_amount decimal(12,2)
)
begin
    declare v_dob date;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    -- Apply age-based discount
    select DateOfBirth into v_dob from Patients where PatientID = p_patient_id;
    set p_final_amount = fn_calculatediscountedamount(p_amount, v_dob);

    start transaction;
        insert into Invoices (PatientID, AppointmentID, InvoiceDate, TotalAmount, IsPaid)
        values (p_patient_id, p_appt_id, curdate(), p_final_amount, 0);
        set p_invoice_id = last_insert_id();

        -- Mark appointment as completed
        update Appointments
        set Status = 'Completed'
        where AppointmentID = p_appt_id;
    commit;
end$$

-- 6.5 Mark invoice as paid
create procedure sp_payinvoice(
    in p_invoice_id int,
    out p_message varchar(255)
)
begin
    declare v_paid tinyint;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    select IsPaid into v_paid from Invoices where InvoiceID = p_invoice_id;

    if v_paid is null then
        set p_message = 'Invoice not found.';
    elseif v_paid = 1 then
        set p_message = 'Invoice is already paid.';
    else
        start transaction;
            update Invoices set IsPaid = 1 where InvoiceID = p_invoice_id;
            set p_message = 'Invoice marked as paid.';
        commit;
    end if;
end$$

-- 6.6 Report: appointments in a date range
create procedure sp_reportappointments(
    in p_from date,
    in p_to date
)
begin
    select
        a.AppointmentID,
        a.AppointmentDate,
        a.AppointmentTime,
        a.Status,
        p.PatientName,
        d.DoctorName,
        dep.DepartmentName
    from Appointments a
    join Patients p on a.PatientID = p.PatientID
    join Doctors d on a.DoctorID = d.DoctorID
    join Departments dep on d.DepartmentID = dep.DepartmentID
    where a.AppointmentDate between p_from and p_to
    order by a.AppointmentDate, a.AppointmentTime;
end$$

-- 6.7 Report: monthly financial summary
create procedure sp_reportmonthlyfinancial(
    in p_year int,
    in p_month int
)
begin
    select
        p.PatientName,
        count(i.InvoiceID) as TotalInvoices,
        sum(i.TotalAmount) as TotalBilled,
        sum(case when i.IsPaid = 1 then i.TotalAmount else 0 end) as Collected,
        sum(case when i.IsPaid = 0 then i.TotalAmount else 0 end) as Outstanding
    from Invoices i
    join Patients p on i.PatientID = p.PatientID
    where year(i.InvoiceDate) = p_year
    and month(i.InvoiceDate) = p_month
    group by p.PatientID, p.PatientName
    order by TotalBilled desc;

    -- Summary row
    select
        fn_monthlyrevenue(p_year, p_month) as MonthlyRevenueCOLLECTED,
        p_year as ReportYear,
        p_month as ReportMonth;
end$$

-- 6.8 Update doctor specialty
create procedure sp_updatedoctorspecialty(
    in p_doctor_id int,
    in p_specialty varchar(100)
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;
    start transaction;
        update Doctors set Specialty = p_specialty where DoctorID = p_doctor_id;
    commit;
end$$

delimiter ;

-- ============================================================
-- SECTION 7: TRIGGERS
-- ============================================================

delimiter $$

-- 7.1 AFTER INSERT on Appointments → audit log
create trigger trg_appt_after_insert
after insert on Appointments
for each row
begin
    insert into AuditLog (TableName, Action, RecordID, Description)
    values (
        'Appointments',
        'INSERT',
        new.AppointmentID,
        concat('New appointment scheduled: Patient=', new.PatientID,
               ', Doctor=', new.DoctorID,
               ', Date=', new.AppointmentDate,
               ', Time=', new.AppointmentTime)
    );
end$$

-- 7.2 AFTER UPDATE on Appointments → audit log status change
create trigger trg_appt_after_update
after update on Appointments
for each row
begin
    if old.Status <> new.Status then
        insert into AuditLog (TableName, Action, RecordID, Description)
        values (
            'Appointments',
            'UPDATE',
            new.AppointmentID,
            concat('Status changed from ', old.Status, ' to ', new.Status)
        );
    end if;
end$$

-- 7.3 BEFORE INSERT on Invoices → prevent duplicate invoice for same appointment
create trigger trg_invoice_before_insert
before insert on Invoices
for each row
begin
    declare v_count int;
    if new.AppointmentID is not null then
        select count(*) into v_count
        from Invoices
        where AppointmentID = new.AppointmentID;
        if v_count > 0 then
            signal sqlstate '45000'
                set message_text = 'An invoice already exists for this appointment.';
        end if;
    end if;
end$$

-- 7.4 AFTER INSERT on Invoices → audit log
create trigger trg_invoice_after_insert
after insert on Invoices
for each row
begin
    insert into AuditLog (TableName, Action, RecordID, Description)
    values (
        'Invoices',
        'INSERT',
        new.InvoiceID,
        concat('Invoice created: Patient=', new.PatientID,
               ', Amount=', new.TotalAmount,
               ', IsPaid=', new.IsPaid)
    );
end$$

-- 7.5 AFTER UPDATE on Invoices (payment) → audit log
create trigger trg_invoice_after_update
after update on Invoices
for each row
begin
    if old.IsPaid <> new.IsPaid and new.IsPaid = 1 then
        insert into AuditLog (TableName, Action, RecordID, Description)
        values (
            'Invoices',
            'UPDATE',
            new.InvoiceID,
            concat('Invoice paid: Amount=', new.TotalAmount,
                   ', PatientID=', new.PatientID)
        );
    end if;
end$$

-- 7.6 AFTER INSERT on Patients → audit log
create trigger trg_patient_after_insert
after insert on Patients
for each row
begin
    insert into AuditLog (TableName, Action, RecordID, Description)
    values (
        'Patients',
        'INSERT',
        new.PatientID,
        concat('New patient registered: ', new.PatientName, ' (', new.Gender, ')')
    );
end$$

delimiter ;

-- ============================================================
-- SECTION 8: DATABASE SECURITY & USER ROLES
-- ============================================================

-- Drop users if they exist (safe re-run)
drop user if exists 'hospital_admin'@'localhost';
drop user if exists 'hospital_doctor'@'localhost';
drop user if exists 'hospital_receptionist'@'localhost';
drop user if exists 'hospital_readonly'@'localhost';

-- 8.1 Admin – full privileges
create user 'hospital_admin'@'localhost' identified by 'Admin@Hosp2025!';
grant all privileges on HospitalManagement.* to 'hospital_admin'@'localhost';

-- 8.2 Doctor – read all; update appointments & view invoices
create user 'hospital_doctor'@'localhost' identified by 'Doctor@Hosp2025!';
grant select on HospitalManagement.* to 'hospital_doctor'@'localhost';
grant update (Status) on HospitalManagement.Appointments to 'hospital_doctor'@'localhost';
grant execute on procedure HospitalManagement.sp_cancelappointment to 'hospital_doctor'@'localhost';
grant execute on procedure HospitalManagement.sp_generateinvoice to 'hospital_doctor'@'localhost';

-- 8.3 Receptionist – manage patients & appointments; view invoices
create user 'hospital_receptionist'@'localhost' identified by 'Recept@Hosp2025!';
grant select, insert, update on HospitalManagement.Patients to 'hospital_receptionist'@'localhost';
grant select, insert, update on HospitalManagement.Appointments to 'hospital_receptionist'@'localhost';
grant select on HospitalManagement.Invoices to 'hospital_receptionist'@'localhost';
grant select on HospitalManagement.Doctors to 'hospital_receptionist'@'localhost';
grant select on HospitalManagement.Departments to 'hospital_receptionist'@'localhost';
grant execute on procedure HospitalManagement.sp_addpatient to 'hospital_receptionist'@'localhost';
grant execute on procedure HospitalManagement.sp_scheduleappointment to 'hospital_receptionist'@'localhost';
grant execute on procedure HospitalManagement.sp_cancelappointment to 'hospital_receptionist'@'localhost';

-- 8.4 Read-only analyst
create user 'hospital_readonly'@'localhost' identified by 'ReadOnly@Hosp2025!';
grant select on HospitalManagement.* to 'hospital_readonly'@'localhost';
grant execute on procedure HospitalManagement.sp_reportappointments to 'hospital_readonly'@'localhost';
grant execute on procedure HospitalManagement.sp_reportmonthlyfinancial to 'hospital_readonly'@'localhost';

flush privileges;

-- ============================================================
-- SECTION 9: SAMPLE QUERIES (for report / demonstration)
-- ============================================================

-- Q1: List all scheduled appointments for today
select * from vw_DailyAppointments
where AppointmentDate = curdate() and Status = 'Scheduled';

-- Q2: Patient visit history
select * from vw_PatientVisitHistory order by TotalVisits desc;

-- Q3: Financial summary per patient
select * from vw_FinancialSummary order by TotalBilled desc;

-- Q4: Outstanding invoices
select * from vw_OutstandingInvoices;

-- Q5: Doctor workload
select * from vw_DoctorWorkload order by TotalAppointments desc;

-- Q6: Monthly revenue for April 2025
select fn_monthlyrevenue(2025, 4) as AprilRevenue;

-- Q7: Age and discounted billing for patient 1
select
    PatientName,
    DateOfBirth,
    fn_getpatientage(DateOfBirth) as Age,
    fn_calculatediscountedamount(500000, DateOfBirth) as DiscountedAmount
from Patients where PatientID = 1;

-- Q8: Audit log
select * from AuditLog order by ChangedAt desc limit 20;

-- Q9: Call stored procedure – schedule a new appointment
call sp_scheduleappointment(1, 2, '2025-04-20', '11:00:00', @appt_id, @msg);
select @appt_id as NewAppointmentID, @msg as Message;

-- Q10: Call stored procedure – generate invoice with auto-discount
call sp_generateinvoice(2, @appt_id, 600000, @inv_id, @final);
select @inv_id as NewInvoiceID, @final as FinalAmountAfterDiscount;

-- Q11: Monthly financial report
call sp_reportmonthlyfinancial(2025, 4);

-- Q12: Appointment report for a date range
call sp_reportappointments('2025-04-10', '2025-04-16');

-- ============================================================
-- END OF SCRIPT
-- ============================================================

EXPLAIN SELECT * FROM Patients WHERE PatientName LIKE '%Nguyen%';

EXPLAIN FORMAT=TRADITIONAL SELECT * FROM Patients WHERE PatientName LIKE '%Nguyen%';

EXPLAIN FORMAT=TRADITIONAL SELECT * FROM Appointments WHERE AppointmentDate = '2025-04-10';
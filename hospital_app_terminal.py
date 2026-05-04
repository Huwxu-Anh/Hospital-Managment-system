"""
Hospital Management System - CLI Application
DATCOM Lab – NEU College of Technology
"""

import mysql.connector
from mysql.connector import Error
from tabulate import tabulate
from datetime import datetime
import os
import re
import getpass


# ============================================================
#  CONFIGURATION
# ============================================================

DB_CONFIG = {
    "host":     os.getenv("DB_HOST",     "127.0.0.1"),
    "database": os.getenv("DB_NAME",     "HospitalManagement"),
    "user":     os.getenv("DB_USER",     "root"),
    "password": os.getenv("DB_PASSWORD", "Matkhaulandautien."),
}

GENDERS  = ["Male", "Female", "Other"]
STATUSES = ["Scheduled", "Completed", "Cancelled"]


# ============================================================
#  DISPLAY HELPERS
# ============================================================

def header(title: str):
    bar = "=" * 50
    print(f"\n{bar}")
    print(f"  {title}")
    print(bar)


def success(msg: str):
    print(f"  [OK]  {msg}")


def error(msg: str):
    print(f"  [ERR] {msg}")


def info(msg: str):
    print(f"  [>>]  {msg}")


def show_table(records, columns):
    if records:
        print("\n" + tabulate(records, headers=columns, tablefmt="grid"))
    else:
        info("No records found.")


# ============================================================
#  INPUT HELPERS
# ============================================================

def get_int(prompt: str, min_val: int = None, max_val: int = None) -> int:
    while True:
        try:
            val = int(input(f"  {prompt}"))
            if min_val is not None and val < min_val:
                error(f"Value must be >= {min_val}.")
                continue
            if max_val is not None and val > max_val:
                error(f"Value must be <= {max_val}.")
                continue
            return val
        except (ValueError, KeyboardInterrupt):
            error("Please enter a valid integer.")


def get_float(prompt: str, min_val: float = 0) -> float:
    while True:
        try:
            val = float(input(f"  {prompt}"))
            if val < min_val:
                error(f"Value must be >= {min_val}.")
                continue
            return val
        except (ValueError, KeyboardInterrupt):
            error("Please enter a valid number.")


def get_date(prompt: str) -> str:
    """Validated date input – returns YYYY-MM-DD string."""
    while True:
        raw = input(f"  {prompt} (YYYY-MM-DD): ").strip()
        try:
            datetime.strptime(raw, "%Y-%m-%d")
            return raw
        except ValueError:
            error("Invalid date format. Use YYYY-MM-DD.")


def get_time(prompt: str) -> str:
    """Validated time input – returns HH:MM:SS string."""
    while True:
        raw = input(f"  {prompt} (HH:MM): ").strip()
        try:
            t = datetime.strptime(raw, "%H:%M")
            return t.strftime("%H:%M:%S")
        except ValueError:
            error("Invalid time format. Use HH:MM.")


def get_phone(prompt: str) -> str:
    """Validated phone number (10-15 digits)."""
    while True:
        raw = input(f"  {prompt}").strip()
        if re.fullmatch(r"0\d{9,14}", raw):
            return raw
        error("Phone must start with 0 and be 10-15 digits.")


def get_choice(prompt: str, options: list) -> str:
    """Pick from a list of options."""
    for i, opt in enumerate(options, 1):
        print(f"    {i}. {opt}")
    while True:
        try:
            idx = int(input(f"  {prompt}")) - 1
            if 0 <= idx < len(options):
                return options[idx]
            error("Choice out of range.")
        except (ValueError, KeyboardInterrupt):
            error("Enter a valid number.")


def get_nonempty(prompt: str, max_len: int = 255) -> str:
    while True:
        val = input(f"  {prompt}").strip()
        if val and len(val) <= max_len:
            return val
        error(f"Input cannot be empty and must be <= {max_len} chars.")


def menu(title: str, options: list) -> str:
    header(title)
    for key, label in options:
        print(f"  {key}. {label}")
    return input("\n  Choose: ").strip()


# ============================================================
#  DATABASE LAYER
# ============================================================

class DB:
    def __init__(self, config: dict):
        self.conn = None
        try:
            self.conn = mysql.connector.connect(**config)
            if self.conn.is_connected():
                success("Connected to HospitalManagement database.")
        except Error as e:
            error(f"Connection failed: {e}")

    def is_ok(self) -> bool:
        return self.conn is not None and self.conn.is_connected()

    def execute(self, sql: str, params=None) -> bool:
        cur = self.conn.cursor()
        try:
            cur.execute(sql, params)
            self.conn.commit()
            return True
        except Error as e:
            error(f"Query error: {e}")
            self.conn.rollback()
            return False
        finally:
            cur.close()

    def fetchall(self, sql: str, params=None):
        cur = self.conn.cursor()
        try:
            cur.execute(sql, params)
            rows = cur.fetchall()
            cols = [d[0] for d in cur.description]
            return rows, cols
        except Error as e:
            error(f"Fetch error: {e}")
            return [], []
        finally:
            cur.close()

    def callproc(self, name: str, args: tuple):
        cur = self.conn.cursor()
        try:
            result = cur.callproc(name, args)
            self.conn.commit()
            # also collect any result sets
            result_sets = []
            import warnings                          # ← thêm
            with warnings.catch_warnings():          # ← thêm
                warnings.simplefilter("ignore")      
            for rs in cur.stored_results():
                rows = rs.fetchall()
                cols = [d[0] for d in rs.description]
                result_sets.append((rows, cols))
            return result, result_sets
        except Error as e:
            error(f"Stored procedure error: {e}")
            self.conn.rollback()
            return None, []
        finally:
            cur.close()

    def query_one(self, sql: str, params=None):
        rows, cols = self.fetchall(sql, params)
        
        if rows:
            return dict(zip(cols, rows[0]))
        return None

    def show(self, sql: str, params=None):
        rows, cols = self.fetchall(sql, params)
        show_table(rows, cols)

    def close(self):
        if self.conn and self.conn.is_connected():
            self.conn.close()


# ============================================================
#  MODULE: PATIENTS
# ============================================================

class PatientModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("PATIENT MANAGEMENT", [
            ("1", "View all patients"),
            ("2", "Add new patient"),
            ("3", "Update patient name / address / phone"),
            ("4", "Delete patient"),
            ("5", "Search by name"),
            ("6", "View patient visit history"),
            ("7", "View financial summary"),
            ("8", "Check patient age & discount"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show("SELECT * FROM Patients ORDER BY PatientID")

        elif choice == "2":
            header("ADD PATIENT")
            name    = get_nonempty("Full name: ", 100)
            dob     = get_date("Date of birth")
            gender  = get_choice("Gender:", GENDERS)
            address = get_nonempty("Address: ", 255)
            phone   = get_phone("Phone number: ")

            result, _ = self.db.callproc(
                "sp_AddPatient",
                (name, dob, gender, address, phone, 0)
            )
            if result is not None:
                success(f"Patient added. ID = {result[5]}")

        elif choice == "3":
            header("UPDATE PATIENT")
            pid = get_int("Patient ID: ", 1)
            rec = self.db.query_one("SELECT * FROM Patients WHERE PatientID=%s", (pid,))
            if not rec:
                error("Patient not found.")
                return
            print(f"  Current name   : {rec['PatientName']}")
            print(f"  Current address: {rec['Address']}")
            print(f"  Current phone  : {rec['PhoneNumber']}")

            new_name    = input("  New name    (Enter to keep): ").strip() or rec["PatientName"]
            new_address = input("  New address (Enter to keep): ").strip() or rec["Address"]
            new_phone_raw = input("  New phone   (Enter to keep): ").strip()
            new_phone   = new_phone_raw if new_phone_raw else rec["PhoneNumber"]

            ok = self.db.execute(
                "UPDATE Patients SET PatientName=%s, Address=%s, PhoneNumber=%s WHERE PatientID=%s",
                (new_name, new_address, new_phone, pid)
            )
            if ok:
                success("Patient updated.")

        elif choice == "4":
            header("DELETE PATIENT")
            pid = get_int("Patient ID: ", 1)
            confirm = input(f"  Confirm delete patient #{pid}? (yes/no): ").strip().lower()
            if confirm == "yes":
                ok = self.db.execute("DELETE FROM Patients WHERE PatientID=%s", (pid,))
                if ok:
                    success("Patient deleted.")
            else:
                info("Cancelled.")

        elif choice == "5":
            header("SEARCH PATIENTS")
            kw = get_nonempty("Name keyword: ")
            self.db.show("SELECT * FROM Patients WHERE PatientName LIKE %s", (f"%{kw}%",))

        elif choice == "6":
            self.db.show("SELECT * FROM vw_PatientVisitHistory ORDER BY TotalVisits DESC")

        elif choice == "7":
            self.db.show("SELECT * FROM vw_FinancialSummary ORDER BY TotalBilled DESC")

        elif choice == "8":
            header("AGE & DISCOUNT CHECK")
            pid = get_int("Patient ID: ", 1)
            amount = get_float("Base invoice amount (VND): ", 0)
            self.db.show(
                """
                SELECT PatientName, DateOfBirth,
                       fn_GetPatientAge(DateOfBirth) AS Age,
                       fn_CalculateDiscountedAmount(%s, DateOfBirth) AS DiscountedAmount
                  FROM Patients WHERE PatientID = %s
                """,
                (amount, pid)
            )


# ============================================================
#  MODULE: DOCTORS
# ============================================================

class DoctorModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("DOCTOR MANAGEMENT", [
            ("1", "View doctor workload"),
            ("2", "Add new doctor"),
            ("3", "Update doctor specialty"),
            ("4", "Delete doctor"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show("SELECT * FROM vw_DoctorWorkload ORDER BY TotalAppointments DESC")

        elif choice == "2":
            header("ADD DOCTOR")
            name      = get_nonempty("Doctor name: ", 100)
            # list departments
            rows, cols = self.db.fetchall("SELECT DepartmentID, DepartmentName FROM Departments")
            show_table(rows, cols)
            dept_id   = get_int("Department ID: ", 1)
            specialty = get_nonempty("Specialty: ", 100)
            ok = self.db.execute(
                "INSERT INTO Doctors (DoctorName, DepartmentID, Specialty) VALUES (%s,%s,%s)",
                (name, dept_id, specialty)
            )
            if ok:
                success("Doctor added.")

        elif choice == "3":
            header("UPDATE DOCTOR SPECIALTY")
            rows, cols = self.db.fetchall("SELECT DoctorID, DoctorName, Specialty FROM Doctors")
            show_table(rows, cols)
            did = get_int("Doctor ID: ", 1)
            new_spec = get_nonempty("New specialty: ", 100)
            result, _ = self.db.callproc("sp_UpdateDoctorSpecialty", (did, new_spec))
            if result is not None:
                success("Specialty updated.")

        elif choice == "4":
            header("DELETE DOCTOR")
            did = get_int("Doctor ID: ", 1)
            confirm = input(f"  Confirm delete doctor #{did}? (yes/no): ").strip().lower()
            if confirm == "yes":
                ok = self.db.execute("DELETE FROM Doctors WHERE DoctorID=%s", (did,))
                if ok:
                    success("Doctor deleted.")
            else:
                info("Cancelled.")


# ============================================================
#  MODULE: DEPARTMENTS
# ============================================================

class DepartmentModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("DEPARTMENT MANAGEMENT", [
            ("1", "View all departments"),
            ("2", "Add department"),
            ("3", "Update department name"),
            ("4", "Delete department"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show("SELECT * FROM Departments ORDER BY DepartmentID")

        elif choice == "2":
            header("ADD DEPARTMENT")
            name = get_nonempty("Department name: ", 100)
            ok = self.db.execute("INSERT INTO Departments (DepartmentName) VALUES (%s)", (name,))
            if ok:
                success("Department added.")

        elif choice == "3":
            header("UPDATE DEPARTMENT")
            self.db.show("SELECT * FROM Departments")
            did  = get_int("Department ID: ", 1)
            name = get_nonempty("New name: ", 100)
            ok = self.db.execute(
                "UPDATE Departments SET DepartmentName=%s WHERE DepartmentID=%s",
                (name, did)
            )
            if ok:
                success("Department updated.")

        elif choice == "4":
            header("DELETE DEPARTMENT")
            did = get_int("Department ID: ", 1)
            confirm = input(f"  Confirm delete department #{did}? (yes/no): ").strip().lower()
            if confirm == "yes":
                ok = self.db.execute("DELETE FROM Departments WHERE DepartmentID=%s", (did,))
                if ok:
                    success("Department deleted.")
            else:
                info("Cancelled.")


# ============================================================
#  MODULE: APPOINTMENTS
# ============================================================

class AppointmentModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("APPOINTMENT MANAGEMENT", [
            ("1", "Today's appointments"),
            ("2", "View all appointments"),
            ("3", "Schedule appointment"),
            ("4", "Cancel appointment"),
            ("5", "Report by date range"),
            ("6", "Outstanding invoices"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show(
                "SELECT * FROM vw_DailyAppointments WHERE AppointmentDate = CURDATE()"
            )

        elif choice == "2":
            self.db.show(
                "SELECT * FROM vw_DailyAppointments ORDER BY AppointmentDate DESC, AppointmentTime"
            )

        elif choice == "3":
            header("SCHEDULE APPOINTMENT")
            # show doctors
            self.db.show("SELECT DoctorID, DoctorName, Specialty FROM Doctors")
            doc_id = get_int("Doctor ID: ", 1)
            # show patients
            self.db.show("SELECT PatientID, PatientName, PhoneNumber FROM Patients")
            pat_id = get_int("Patient ID: ", 1)
            date   = get_date("Appointment date")
            time   = get_time("Appointment time")

            result, _ = self.db.callproc(
                "sp_ScheduleAppointment",
                (doc_id, pat_id, date, time, 0, "")
            )
            if result is not None:
                if result[4] == -1:
                    error(result[5])
                else:
                    success(f"Appointment scheduled. ID = {result[4]}")

        elif choice == "4":
            header("CANCEL APPOINTMENT")
            self.db.show(
                "SELECT AppointmentID, AppointmentDate, AppointmentTime, Status, PatientID, DoctorID "
                "FROM Appointments WHERE Status = 'Scheduled' ORDER BY AppointmentDate"
            )
            appt_id = get_int("Appointment ID to cancel: ", 1)
            result, _ = self.db.callproc("sp_CancelAppointment", (appt_id, ""))
            if result is not None:
                msg = result[1]
                if "successfully" in msg:
                    success(msg)
                else:
                    error(msg)

        elif choice == "5":
            header("APPOINTMENT REPORT")
            date_from = get_date("From date")
            date_to   = get_date("To date")
            _, result_sets = self.db.callproc("sp_ReportAppointments", (date_from, date_to))
            for rows, cols in result_sets:
                show_table(rows, cols)

        elif choice == "6":
            self.db.show("SELECT * FROM vw_OutstandingInvoices")


# ============================================================
#  MODULE: INVOICES
# ============================================================

class InvoiceModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("INVOICE MANAGEMENT", [
            ("1", "View all invoices"),
            ("2", "Generate invoice (with auto-discount)"),
            ("3", "Mark invoice as paid"),
            ("4", "Outstanding invoices"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show(
                "SELECT i.InvoiceID, p.PatientName, i.AppointmentID, "
                "i.InvoiceDate, i.TotalAmount, "
                "CASE WHEN i.IsPaid=1 THEN 'Paid' ELSE 'Unpaid' END AS Status "
                "FROM Invoices i JOIN Patients p ON i.PatientID=p.PatientID "
                "ORDER BY i.InvoiceDate DESC"
            )

        elif choice == "2":
            header("GENERATE INVOICE")
            self.db.show("SELECT PatientID, PatientName, DateOfBirth FROM Patients")
            pat_id  = get_int("Patient ID: ", 1)
            appt_id = get_int("Appointment ID (0 if none): ", 0)
            amount  = get_float("Base amount (VND): ", 0)

            appt_param = appt_id if appt_id > 0 else None

            result, _ = self.db.callproc(
                "sp_GenerateInvoice",
                (pat_id, appt_param, amount, 0, 0.0)
            )
            if result is not None:
                success(
                    f"Invoice created. ID = {result[3]}  |  "
                    f"Final amount (after discount) = {result[4]:,.0f} VND"
                )

        elif choice == "3":
            header("MARK INVOICE AS PAID")
            self.db.show(
                "SELECT InvoiceID, PatientID, InvoiceDate, TotalAmount "
                "FROM Invoices WHERE IsPaid=0 ORDER BY InvoiceDate"
            )
            inv_id = get_int("Invoice ID: ", 1)
            result, _ = self.db.callproc("sp_PayInvoice", (inv_id, ""))
            if result is not None:
                msg = result[1]
                if "paid" in msg:
                    success(msg)
                else:
                    error(msg)

        elif choice == "4":
            self.db.show("SELECT * FROM vw_OutstandingInvoices")


# ============================================================
#  MODULE: REPORTS
# ============================================================

class ReportModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("REPORTS", [
            ("1", "Monthly financial report"),
            ("2", "Monthly revenue (quick figure)"),
            ("3", "Doctor workload"),
            ("4", "Patient visit history"),
            ("5", "Financial summary per patient"),
            ("0", "Back"),
        ])

        if choice == "1":
            header("MONTHLY FINANCIAL REPORT")
            year  = get_int("Year: ", 2000, 2100)
            month = get_int("Month (1-12): ", 1, 12)
            _, result_sets = self.db.callproc("sp_ReportMonthlyFinancial", (year, month))
            for rows, cols in result_sets:
                show_table(rows, cols)

        elif choice == "2":
            header("MONTHLY REVENUE")
            year  = get_int("Year: ", 2000, 2100)
            month = get_int("Month (1-12): ", 1, 12)
            self.db.show(
                "SELECT fn_MonthlyRevenue(%s, %s) AS MonthlyRevenue_VND",
                (year, month)
            )

        elif choice == "3":
            self.db.show("SELECT * FROM vw_DoctorWorkload ORDER BY TotalAppointments DESC")

        elif choice == "4":
            self.db.show("SELECT * FROM vw_PatientVisitHistory ORDER BY TotalVisits DESC")

        elif choice == "5":
            self.db.show("SELECT * FROM vw_FinancialSummary ORDER BY TotalBilled DESC")


# ============================================================
#  MODULE: AUDIT LOG
# ============================================================

class AuditModule:
    def __init__(self, db: DB):
        self.db = db

    def run(self):
        choice = menu("AUDIT LOG", [
            ("1", "Latest 20 entries"),
            ("2", "Filter by table"),
            ("3", "Filter by action (INSERT/UPDATE/DELETE)"),
            ("0", "Back"),
        ])

        if choice == "1":
            self.db.show(
                "SELECT * FROM AuditLog ORDER BY ChangedAt DESC LIMIT 20"
            )

        elif choice == "2":
            table = get_choice("Table:", ["Appointments", "Invoices", "Patients"])
            self.db.show(
                "SELECT * FROM AuditLog WHERE TableName=%s ORDER BY ChangedAt DESC LIMIT 30",
                (table,)
            )

        elif choice == "3":
            action = get_choice("Action:", ["INSERT", "UPDATE", "DELETE"])
            self.db.show(
                "SELECT * FROM AuditLog WHERE Action=%s ORDER BY ChangedAt DESC LIMIT 30",
                (action,)
            )


# ============================================================
#  MAIN APPLICATION
# ============================================================

class HospitalApp:
    def __init__(self):
        # Prompt for password if not set in env
        pw = os.getenv("DB_PASSWORD", "")
        if not pw:
            pw = getpass.getpass("  DB password: ")
        DB_CONFIG["password"] = pw

        self.db = DB(DB_CONFIG)
        if not self.db.is_ok():
            return

        self.patients     = PatientModule(self.db)
        self.doctors      = DoctorModule(self.db)
        self.departments  = DepartmentModule(self.db)
        self.appointments = AppointmentModule(self.db)
        self.invoices     = InvoiceModule(self.db)
        self.reports      = ReportModule(self.db)
        self.audit        = AuditModule(self.db)

    def run(self):
        if not self.db.is_ok():
            error("No database connection. Exiting.")
            return

        while True:
            choice = menu("HOSPITAL MANAGEMENT SYSTEM  |  DATCOM Lab", [
                ("1", "Patients"),
                ("2", "Doctors"),
                ("3", "Departments"),
                ("4", "Appointments"),
                ("5", "Invoices"),
                ("6", "Reports"),
                ("7", "Audit Log"),
                ("0", "Exit"),
            ])

            if choice == "1":
                self.patients.run()
            elif choice == "2":
                self.doctors.run()
            elif choice == "3":
                self.departments.run()
            elif choice == "4":
                self.appointments.run()
            elif choice == "5":
                self.invoices.run()
            elif choice == "6":
                self.reports.run()
            elif choice == "7":
                self.audit.run()
            elif choice == "0":
                info("Goodbye!")
                self.db.close()
                break
            else:
                error("Invalid choice. Try again.")


# ============================================================
#  ENTRY POINT
# ============================================================

if __name__ == "__main__":
    app = HospitalApp()
    app.run()

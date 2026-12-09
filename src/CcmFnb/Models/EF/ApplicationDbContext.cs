using System;
using System.Collections.Generic;
using CcmFnb.Models.Entities;
using Microsoft.EntityFrameworkCore;

namespace CcmFnb.Models.EF;

public partial class ApplicationDbContext : DbContext
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Account> Accounts { get; set; }

    public virtual DbSet<AuditLog> AuditLogs { get; set; }

    public virtual DbSet<Care> Cares { get; set; }

    public virtual DbSet<CarePolicy> CarePolicies { get; set; }

    public virtual DbSet<CareRule> CareRules { get; set; }

    public virtual DbSet<CareType> CareTypes { get; set; }

    public virtual DbSet<ChatPolicy> ChatPolicies { get; set; }

    public virtual DbSet<Contact> Contacts { get; set; }

    public virtual DbSet<Conversation> Conversations { get; set; }

    public virtual DbSet<Customer> Customers { get; set; }

    public virtual DbSet<CustomerAccount> CustomerAccounts { get; set; }

    public virtual DbSet<CustomerHealthSnapshot> CustomerHealthSnapshots { get; set; }

    public virtual DbSet<CustomerSurvey> CustomerSurveys { get; set; }

    public virtual DbSet<Department> Departments { get; set; }

    public virtual DbSet<Employee> Employees { get; set; }

    public virtual DbSet<Faq> Faqs { get; set; }

    public virtual DbSet<FaqUnanswered> FaqUnanswereds { get; set; }

    public virtual DbSet<Feedback> Feedbacks { get; set; }

    public virtual DbSet<FeedbackHistory> FeedbackHistories { get; set; }

    public virtual DbSet<Holiday> Holidays { get; set; }

    public virtual DbSet<Message> Messages { get; set; }

    public virtual DbSet<Province> Provinces { get; set; }

    public virtual DbSet<Setting> Settings { get; set; }

    public virtual DbSet<SlaPolicy> SlaPolicies { get; set; }

    public virtual DbSet<VwCareAlert> VwCareAlerts { get; set; }

    public virtual DbSet<VwCareSchedule> VwCareSchedules { get; set; }

    public virtual DbSet<VwConversationInbox> VwConversationInboxes { get; set; }

    public virtual DbSet<VwCustomerAccountList> VwCustomerAccountLists { get; set; }

    public virtual DbSet<VwCustomerHealth> VwCustomerHealths { get; set; }

    public virtual DbSet<VwCustomerHealthTrend> VwCustomerHealthTrends { get; set; }

    public virtual DbSet<VwCustomerOverview> VwCustomerOverviews { get; set; }

    public virtual DbSet<VwEffectiveSetting> VwEffectiveSettings { get; set; }

    public virtual DbSet<VwFeedbackSla> VwFeedbackSlas { get; set; }

    public virtual DbSet<VwInteractionHistory> VwInteractionHistories { get; set; }

    public virtual DbSet<VwMyCareTask> VwMyCareTasks { get; set; }

    public virtual DbSet<VwNeglectedCustomer> VwNeglectedCustomers { get; set; }

    public virtual DbSet<VwOpenFeedback> VwOpenFeedbacks { get; set; }

    public virtual DbSet<VwPendingSurvey> VwPendingSurveys { get; set; }

    public virtual DbSet<VwSatisfactionScore> VwSatisfactionScores { get; set; }

    public virtual DbSet<VwSystemSetting> VwSystemSettings { get; set; }

    public virtual DbSet<Ward> Wards { get; set; }

    public virtual DbSet<WorkingHour> WorkingHours { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Account>(entity =>
        {
            entity.HasKey(e => e.AccountId).HasName("PK__ACCOUNT__349DA586F61185FF");

            entity.ToTable("ACCOUNT", tb => tb.HasTrigger("trg_Account_AuditLog"));

            entity.HasIndex(e => e.Username, "UQ__ACCOUNT__536C85E4158466BD").IsUnique();

            entity.HasIndex(e => e.EmployeeId, "UQ__ACCOUNT__7AD04FF0A2E8EB5C").IsUnique();

            entity.Property(e => e.AccountId).HasColumnName("AccountID");
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.PasswordHash)
                .HasMaxLength(255)
                .IsUnicode(false);
            entity.Property(e => e.Role).HasMaxLength(30);
            entity.Property(e => e.Username).HasMaxLength(50);

            entity.HasOne(d => d.Employee).WithOne(p => p.Account)
                .HasForeignKey<Account>(d => d.EmployeeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Account_Employee");
        });

        modelBuilder.Entity<AuditLog>(entity =>
        {
            entity.HasKey(e => e.LogId).HasName("PK__AUDIT_LO__5E5499A8B814957A");

            entity.ToTable("AUDIT_LOG");

            entity.HasIndex(e => e.LogTime, "IDX_AuditLog_LogTime").IsDescending();

            entity.HasIndex(e => new { e.TableName, e.RecordId }, "IDX_AuditLog_Table_Record");

            entity.Property(e => e.LogId).HasColumnName("LogID");
            entity.Property(e => e.Action).HasMaxLength(30);
            entity.Property(e => e.Detail).HasMaxLength(500);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.LogTime).HasPrecision(0);
            entity.Property(e => e.RecordId).HasColumnName("RecordID");
            entity.Property(e => e.TableName).HasMaxLength(50);

            entity.HasOne(d => d.Employee).WithMany(p => p.AuditLogs)
                .HasForeignKey(d => d.EmployeeId)
                .HasConstraintName("FK_AuditLog_Employee");
        });

        modelBuilder.Entity<Care>(entity =>
        {
            entity.HasKey(e => e.CareId).HasName("PK__CARE__544993E7BBDE66E5");

            entity.ToTable("CARE", tb =>
                {
                    tb.HasTrigger("trg_Care_ValidateLinks");
                    tb.HasTrigger("trg_Care_ValidateSatisfaction");
                });

            entity.HasIndex(e => new { e.AssignedEmployeeId, e.Status }, "IDX_Care_Assigned");

            entity.HasIndex(e => new { e.CustomerId, e.CareDate }, "IDX_Care_CustomerID_CareDate");

            entity.HasIndex(e => e.EmployeeId, "IDX_Care_EmployeeID");

            entity.HasIndex(e => e.NextAppointmentDate, "IDX_Care_NextAppointmentDate");

            entity.HasIndex(e => new { e.Status, e.ScheduledDate }, "IDX_Care_Status_Scheduled");

            entity.HasIndex(e => new { e.RuleId, e.CustomerId, e.SourceKey }, "UX_Care_RuleEvent").IsUnique();

            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.AssignedEmployeeId).HasColumnName("AssignedEmployeeID");
            entity.Property(e => e.CancelReason).HasMaxLength(300);
            entity.Property(e => e.CareType).HasMaxLength(80);
            entity.Property(e => e.Content).HasMaxLength(1000);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.Result).HasMaxLength(200);
            entity.Property(e => e.RuleId).HasColumnName("RuleID");
            entity.Property(e => e.SourceKey).HasMaxLength(100);
            entity.Property(e => e.Status).HasMaxLength(20);

            entity.HasOne(d => d.AssignedEmployee).WithMany(p => p.CareAssignedEmployees)
                .HasForeignKey(d => d.AssignedEmployeeId)
                .HasConstraintName("FK_Care_Assigned");

            entity.HasOne(d => d.CareTypeNavigation).WithMany(p => p.Cares)
                .HasPrincipalKey(p => p.TypeName)
                .HasForeignKey(d => d.CareType)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Care_Type");

            entity.HasOne(d => d.Customer).WithMany(p => p.Cares)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Care_Customer");

            entity.HasOne(d => d.Employee).WithMany(p => p.CareEmployees)
                .HasForeignKey(d => d.EmployeeId)
                .HasConstraintName("FK_Care_Employee");

            entity.HasOne(d => d.Feedback).WithMany(p => p.Cares)
                .HasForeignKey(d => d.FeedbackId)
                .HasConstraintName("FK_Care_Feedback");

            entity.HasOne(d => d.Rule).WithMany(p => p.Cares)
                .HasForeignKey(d => d.RuleId)
                .HasConstraintName("FK_Care_Rule");
        });

        modelBuilder.Entity<CarePolicy>(entity =>
        {
            entity.HasKey(e => e.PolicyId).HasName("PK__CARE_POL__2E133944D5FD9AE1");

            entity.ToTable("CARE_POLICY");

            entity.Property(e => e.PolicyId).HasColumnName("PolicyID");
        });

        modelBuilder.Entity<CareRule>(entity =>
        {
            entity.HasKey(e => e.RuleId).HasName("PK__CARE_RUL__110458C23CCC8D46");

            entity.ToTable("CARE_RULE");

            entity.HasIndex(e => e.RuleName, "UQ__CARE_RUL__B88BAC0E686B9ECB").IsUnique();

            entity.Property(e => e.RuleId).HasColumnName("RuleID");
            entity.Property(e => e.CareType).HasMaxLength(80);
            entity.Property(e => e.RuleName).HasMaxLength(100);
            entity.Property(e => e.TriggerEvent).HasMaxLength(30);

            entity.HasOne(d => d.CareTypeNavigation).WithMany(p => p.CareRules)
                .HasPrincipalKey(p => p.TypeName)
                .HasForeignKey(d => d.CareType)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareRule_Type");
        });

        modelBuilder.Entity<CareType>(entity =>
        {
            entity.HasKey(e => e.CareTypeId).HasName("PK__CARE_TYP__53A187944B02C574");

            entity.ToTable("CARE_TYPE");

            entity.HasIndex(e => e.TypeName, "UQ__CARE_TYP__D4E7DFA840CB3D63").IsUnique();

            entity.Property(e => e.CareTypeId).HasColumnName("CareTypeID");
            entity.Property(e => e.TypeName).HasMaxLength(80);
        });

        modelBuilder.Entity<ChatPolicy>(entity =>
        {
            entity.HasKey(e => e.PolicyId).HasName("PK__CHAT_POL__2E13394403F726CD");

            entity.ToTable("CHAT_POLICY");

            entity.Property(e => e.PolicyId).HasColumnName("PolicyID");
        });

        modelBuilder.Entity<Contact>(entity =>
        {
            entity.HasKey(e => e.ContactId).HasName("PK__CONTACT__5C6625BB720B4086");

            entity.ToTable("CONTACT", tb => tb.HasTrigger("trg_Contact_ValidateLinks"));

            entity.HasIndex(e => e.CareId, "IDX_Contact_Care");

            entity.HasIndex(e => new { e.CustomerId, e.ContactTime }, "IDX_Contact_CustomerID_ContactTime");

            entity.HasIndex(e => e.EmployeeId, "IDX_Contact_EmployeeID");

            entity.HasIndex(e => e.FeedbackId, "IDX_Contact_Feedback");

            entity.Property(e => e.ContactId).HasColumnName("ContactID");
            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.Channel).HasMaxLength(50);
            entity.Property(e => e.ContactTime).HasColumnType("datetime");
            entity.Property(e => e.Content).HasMaxLength(1000);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.Direction).HasMaxLength(10);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.Result).HasMaxLength(200);

            entity.HasOne(d => d.Care).WithMany(p => p.Contacts)
                .HasForeignKey(d => d.CareId)
                .HasConstraintName("FK_Contact_Care");

            entity.HasOne(d => d.Customer).WithMany(p => p.Contacts)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Contact_Customer");

            entity.HasOne(d => d.Employee).WithMany(p => p.Contacts)
                .HasForeignKey(d => d.EmployeeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Contact_Employee");

            entity.HasOne(d => d.Feedback).WithMany(p => p.Contacts)
                .HasForeignKey(d => d.FeedbackId)
                .HasConstraintName("FK_Contact_Feedback");
        });

        modelBuilder.Entity<Conversation>(entity =>
        {
            entity.HasKey(e => e.ConversationId).HasName("PK__CONVERSA__C050D897593A772B");

            entity.ToTable("CONVERSATION");

            entity.HasIndex(e => new { e.AssignedEmployeeId, e.Status }, "IDX_Conversation_Assignee");

            entity.HasIndex(e => new { e.Status, e.LastCustomerMessageTime }, "IDX_Conversation_Status");

            entity.HasIndex(e => e.CustomerId, "UX_Conversation_OpenCustomer").IsUnique();

            entity.Property(e => e.ConversationId).HasColumnName("ConversationID");
            entity.Property(e => e.AssignedEmployeeId).HasColumnName("AssignedEmployeeID");
            entity.Property(e => e.ClosedByEmployeeId).HasColumnName("ClosedByEmployeeID");
            entity.Property(e => e.ClosedTime).HasPrecision(0);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.FirstResponseTime).HasPrecision(0);
            entity.Property(e => e.LastCustomerMessageTime).HasPrecision(0);
            entity.Property(e => e.LastMessageTime).HasPrecision(0);
            entity.Property(e => e.OpenedTime).HasPrecision(0);
            entity.Property(e => e.Status).HasMaxLength(10);

            entity.HasOne(d => d.AssignedEmployee).WithMany(p => p.ConversationAssignedEmployees)
                .HasForeignKey(d => d.AssignedEmployeeId)
                .HasConstraintName("FK_Conversation_Assignee");

            entity.HasOne(d => d.ClosedByEmployee).WithMany(p => p.ConversationClosedByEmployees)
                .HasForeignKey(d => d.ClosedByEmployeeId)
                .HasConstraintName("FK_Conversation_ClosedBy");

            entity.HasOne(d => d.Customer).WithOne(p => p.Conversation)
                .HasForeignKey<Conversation>(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Conversation_Customer");
        });

        modelBuilder.Entity<Customer>(entity =>
        {
            entity.HasKey(e => e.CustomerId).HasName("PK__CUSTOMER__A4AE64B81B44D8E4");

            entity.ToTable("CUSTOMER", tb =>
                {
                    tb.HasTrigger("trg_Customer_CancelCareOnDeactivate");
                    tb.HasTrigger("trg_Customer_PreventDelete");
                });

            entity.HasIndex(e => e.CreatedDate, "IDX_Customer_CreatedDate");

            entity.HasIndex(e => e.OwnerEmployeeId, "IDX_Customer_Owner");

            entity.HasIndex(e => e.Email, "UX_Customer_Email").IsUnique();

            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.Address).HasMaxLength(255);
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.Gender).HasMaxLength(10);
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.Source).HasMaxLength(50);

            entity.HasOne(d => d.OwnerEmployee).WithMany(p => p.Customers)
                .HasForeignKey(d => d.OwnerEmployeeId)
                .HasConstraintName("FK_Customer_Owner");

            entity.HasOne(d => d.ProvinceCodeNavigation).WithMany(p => p.Customers)
                .HasForeignKey(d => d.ProvinceCode)
                .HasConstraintName("FK_Customer_Province");

            entity.HasOne(d => d.WardCodeNavigation).WithMany(p => p.Customers)
                .HasForeignKey(d => d.WardCode)
                .HasConstraintName("FK_Customer_Ward");
        });

        modelBuilder.Entity<CustomerAccount>(entity =>
        {
            entity.HasKey(e => e.CustomerAccountId).HasName("PK__CUSTOMER__4212CC6AA8007D09");

            entity.ToTable("CUSTOMER_ACCOUNT", tb => tb.HasTrigger("trg_CustomerAccount_AuditLog"));

            entity.HasIndex(e => e.Username, "UQ__CUSTOMER__536C85E46280801A").IsUnique();

            entity.HasIndex(e => e.CustomerId, "UQ__CUSTOMER__A4AE64B913E63BA2").IsUnique();

            entity.HasIndex(e => e.Email, "UQ__CUSTOMER__A9D10534AA6F03B6").IsUnique();

            entity.Property(e => e.CustomerAccountId).HasColumnName("CustomerAccountID");
            entity.Property(e => e.ApprovedByEmployeeId).HasColumnName("ApprovedByEmployeeID");
            entity.Property(e => e.ApprovedDate).HasColumnType("datetime");
            entity.Property(e => e.CreatedDate).HasColumnType("datetime");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.LastLoginTime).HasColumnType("datetime");
            entity.Property(e => e.PasswordHash)
                .HasMaxLength(255)
                .IsUnicode(false);
            entity.Property(e => e.RejectReason).HasMaxLength(300);
            entity.Property(e => e.Username).HasMaxLength(50);

            entity.HasOne(d => d.ApprovedByEmployee).WithMany(p => p.CustomerAccounts)
                .HasForeignKey(d => d.ApprovedByEmployeeId)
                .HasConstraintName("FK_CustomerAccount_Employee");

            entity.HasOne(d => d.Customer).WithOne(p => p.CustomerAccount)
                .HasForeignKey<CustomerAccount>(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CustomerAccount_Customer");
        });

        modelBuilder.Entity<CustomerHealthSnapshot>(entity =>
        {
            entity.HasKey(e => e.SnapshotId).HasName("PK_CustomerHealthSnapshot");

            entity.ToTable("CUSTOMER_HEALTH_SNAPSHOT");

            entity.HasIndex(e => new { e.CustomerId, e.SnapshotDate }, "UQ_CustomerHealthSnapshot_Day").IsUnique();

            entity.Property(e => e.SnapshotId).HasColumnName("SnapshotID");
            entity.Property(e => e.CreatedTime).HasColumnType("datetime");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.HealthStatus).HasMaxLength(20);

            entity.HasOne(d => d.Customer).WithMany(p => p.CustomerHealthSnapshots)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CustomerHealthSnapshot_Customer");
        });

        modelBuilder.Entity<CustomerSurvey>(entity =>
        {
            entity.HasKey(e => e.SurveyId).HasName("PK__CUSTOMER__A5481F9DF4E4A626");

            entity.ToTable("CUSTOMER_SURVEY", tb => tb.HasTrigger("trg_Survey_LowScore"));

            entity.HasIndex(e => new { e.CustomerId, e.SubmittedTime }, "IDX_Survey_Customer_Time");

            entity.HasIndex(e => e.CareId, "UX_Survey_Care").IsUnique();

            entity.HasIndex(e => e.FeedbackId, "UX_Survey_Feedback").IsUnique();

            entity.Property(e => e.SurveyId).HasColumnName("SurveyID");
            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.Channel).HasMaxLength(10);
            entity.Property(e => e.Comment).HasMaxLength(500);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.SubmittedByEmployeeId).HasColumnName("SubmittedByEmployeeID");
            entity.Property(e => e.SubmittedTime).HasPrecision(0);

            entity.HasOne(d => d.Care).WithOne(p => p.CustomerSurvey)
                .HasForeignKey<CustomerSurvey>(d => d.CareId)
                .HasConstraintName("FK_Survey_Care");

            entity.HasOne(d => d.Customer).WithMany(p => p.CustomerSurveys)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Survey_Customer");

            entity.HasOne(d => d.Feedback).WithOne(p => p.CustomerSurvey)
                .HasForeignKey<CustomerSurvey>(d => d.FeedbackId)
                .HasConstraintName("FK_Survey_Feedback");

            entity.HasOne(d => d.SubmittedByEmployee).WithMany(p => p.CustomerSurveys)
                .HasForeignKey(d => d.SubmittedByEmployeeId)
                .HasConstraintName("FK_Survey_Employee");
        });

        modelBuilder.Entity<Department>(entity =>
        {
            entity.HasKey(e => e.DepartmentId).HasName("PK__DEPARTME__B2079BCD6B1B6D9C");

            entity.ToTable("DEPARTMENT");

            entity.HasIndex(e => e.DepartmentName, "UQ__DEPARTME__D949CC340062A6F1").IsUnique();

            entity.Property(e => e.DepartmentId).HasColumnName("DepartmentID");
            entity.Property(e => e.DepartmentName).HasMaxLength(100);
        });

        modelBuilder.Entity<Employee>(entity =>
        {
            entity.HasKey(e => e.EmployeeId).HasName("PK__EMPLOYEE__7AD04FF10F30EA1F");

            entity.ToTable("EMPLOYEE", tb => tb.HasTrigger("trg_Employee_AuditLog"));

            entity.HasIndex(e => e.DepartmentId, "IDX_Employee_DepartmentID");

            entity.HasIndex(e => e.Phone, "UQ__EMPLOYEE__5C7E359EB50C4899").IsUnique();

            entity.HasIndex(e => e.Email, "UQ__EMPLOYEE__A9D105340863D80A").IsUnique();

            entity.HasIndex(e => e.DepartmentId, "UX_Employee_DepartmentManager").IsUnique();

            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.DepartmentId).HasColumnName("DepartmentID");
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.FullName).HasMaxLength(100);
            entity.Property(e => e.Gender).HasMaxLength(10);
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.Position).HasMaxLength(50);

            entity.HasOne(d => d.Department).WithOne(p => p.Employee)
                .HasForeignKey<Employee>(d => d.DepartmentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Employee_Department");
        });

        modelBuilder.Entity<Faq>(entity =>
        {
            entity.HasKey(e => e.FaqId).HasName("PK__FAQ__9C741C232D42E544");

            entity.ToTable("FAQ");

            entity.Property(e => e.FaqId).HasColumnName("FaqID");
            entity.Property(e => e.Answer).HasMaxLength(2000);
            entity.Property(e => e.Keywords).HasMaxLength(300);
            entity.Property(e => e.Question).HasMaxLength(300);
            entity.Property(e => e.Topic).HasMaxLength(50);
        });

        modelBuilder.Entity<FaqUnanswered>(entity =>
        {
            entity.HasKey(e => e.UnansweredId).HasName("PK__FAQ_UNAN__8D0BCB89BF6E926E");

            entity.ToTable("FAQ_UNANSWERED");

            entity.HasIndex(e => new { e.IsResolved, e.AskedTime }, "IX_FaqUnanswered_Resolved").IsDescending(false, true);

            entity.Property(e => e.UnansweredId).HasColumnName("UnansweredID");
            entity.Property(e => e.AskedTime).HasColumnType("datetime");
            entity.Property(e => e.CustomerAccountId).HasColumnName("CustomerAccountID");
            entity.Property(e => e.Note).HasMaxLength(500);
            entity.Property(e => e.Question).HasMaxLength(500);
            entity.Property(e => e.ResolvedTime).HasColumnType("datetime");

            entity.HasOne(d => d.CustomerAccount).WithMany(p => p.FaqUnanswereds)
                .HasForeignKey(d => d.CustomerAccountId)
                .HasConstraintName("FK_FaqUnanswered_CustomerAccount");
        });

        modelBuilder.Entity<Feedback>(entity =>
        {
            entity.HasKey(e => e.FeedbackId).HasName("PK__FEEDBACK__6A4BEDF644CA245E");

            entity.ToTable("FEEDBACK", tb =>
                {
                    tb.HasTrigger("trg_Feedback_AuditLog");
                    tb.HasTrigger("trg_Feedback_FillResolvedDate");
                    tb.HasTrigger("trg_Feedback_History");
                    tb.HasTrigger("trg_Feedback_SetDueBySLA");
                });

            entity.HasIndex(e => e.CustomerId, "IDX_Feedback_CustomerID");

            entity.HasIndex(e => e.DueDate, "IDX_Feedback_DueDate");

            entity.HasIndex(e => e.EmployeeId, "IDX_Feedback_EmployeeID");

            entity.HasIndex(e => e.FeedbackStatus, "IDX_Feedback_Status");

            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.CauseCategory).HasMaxLength(30);
            entity.Property(e => e.Channel).HasMaxLength(20);
            entity.Property(e => e.Content).HasMaxLength(2000);
            entity.Property(e => e.CreatedTime).HasColumnType("datetime");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.EscalatedTime).HasColumnType("datetime");
            entity.Property(e => e.FeedbackStatus).HasMaxLength(50);
            entity.Property(e => e.FeedbackType).HasMaxLength(50);
            entity.Property(e => e.FirstResponseTime).HasColumnType("datetime");
            entity.Property(e => e.Note).HasMaxLength(500);
            entity.Property(e => e.Resolution).HasMaxLength(1000);

            entity.HasOne(d => d.Customer).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Feedback_Customer");

            entity.HasOne(d => d.Employee).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.EmployeeId)
                .HasConstraintName("FK_Feedback_Employee");

            entity.HasOne(d => d.PriorityNavigation).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.Priority)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Feedback_Sla");
        });

        modelBuilder.Entity<FeedbackHistory>(entity =>
        {
            entity.HasKey(e => e.HistoryId).HasName("PK__FEEDBACK__4D7B4ADD344107E3");

            entity.ToTable("FEEDBACK_HISTORY");

            entity.HasIndex(e => new { e.FeedbackId, e.ChangedTime }, "IDX_FeedbackHistory_Feedback");

            entity.Property(e => e.HistoryId).HasColumnName("HistoryID");
            entity.Property(e => e.ChangedByEmployeeId).HasColumnName("ChangedByEmployeeID");
            entity.Property(e => e.ChangedTime).HasPrecision(0);
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.NewEmployeeId).HasColumnName("NewEmployeeID");
            entity.Property(e => e.NewStatus).HasMaxLength(50);
            entity.Property(e => e.Note).HasMaxLength(1000);
            entity.Property(e => e.OldEmployeeId).HasColumnName("OldEmployeeID");
            entity.Property(e => e.OldStatus).HasMaxLength(50);
            entity.Property(e => e.Step).HasMaxLength(30);

            entity.HasOne(d => d.ChangedByEmployee).WithMany(p => p.FeedbackHistories)
                .HasForeignKey(d => d.ChangedByEmployeeId)
                .HasConstraintName("FK_FeedbackHistory_Changer");

            entity.HasOne(d => d.Feedback).WithMany(p => p.FeedbackHistories)
                .HasForeignKey(d => d.FeedbackId)
                .HasConstraintName("FK_FeedbackHistory_Feedback");
        });

        modelBuilder.Entity<Holiday>(entity =>
        {
            entity.HasKey(e => e.HolidayDate).HasName("PK__HOLIDAY__F1ADD9D0F9789D0D");

            entity.ToTable("HOLIDAY");

            entity.Property(e => e.HolidayName).HasMaxLength(100);
        });

        modelBuilder.Entity<Message>(entity =>
        {
            entity.HasKey(e => e.MessageId).HasName("PK__MESSAGE__C87C037CD3A76742");

            entity.ToTable("MESSAGE", tb => tb.HasTrigger("trg_Message_Validate"));

            entity.HasIndex(e => new { e.ConversationId, e.MessageId }, "IDX_Message_Conversation");

            entity.Property(e => e.MessageId).HasColumnName("MessageID");
            entity.Property(e => e.Body).HasMaxLength(2000);
            entity.Property(e => e.ConversationId).HasColumnName("ConversationID");
            entity.Property(e => e.ReadTime).HasPrecision(0);
            entity.Property(e => e.SenderCustomerId).HasColumnName("SenderCustomerID");
            entity.Property(e => e.SenderEmployeeId).HasColumnName("SenderEmployeeID");
            entity.Property(e => e.SenderType).HasMaxLength(10);
            entity.Property(e => e.SentTime).HasPrecision(0);

            entity.HasOne(d => d.Conversation).WithMany(p => p.Messages)
                .HasForeignKey(d => d.ConversationId)
                .HasConstraintName("FK_Message_Conversation");

            entity.HasOne(d => d.SenderCustomer).WithMany(p => p.Messages)
                .HasForeignKey(d => d.SenderCustomerId)
                .HasConstraintName("FK_Message_Customer");

            entity.HasOne(d => d.SenderEmployee).WithMany(p => p.Messages)
                .HasForeignKey(d => d.SenderEmployeeId)
                .HasConstraintName("FK_Message_Employee");
        });

        modelBuilder.Entity<Province>(entity =>
        {
            entity.HasKey(e => e.ProvinceCode).HasName("PK__PROVINCE__11D9FAD41A0C40CC");

            entity.ToTable("PROVINCE");

            entity.Property(e => e.ProvinceCode).ValueGeneratedNever();
            entity.Property(e => e.DivisionType).HasMaxLength(50);
            entity.Property(e => e.ProvinceName).HasMaxLength(100);
        });

        modelBuilder.Entity<Setting>(entity =>
        {
            entity.HasKey(e => e.SettingId).HasName("PK__SETTINGS__54372AFD8B2BA4DE");

            entity.ToTable("SETTINGS");

            entity.HasIndex(e => new { e.EmployeeId, e.SettingKey }, "UQ_Settings_Scope").IsUnique();

            entity.Property(e => e.SettingId).HasColumnName("SettingID");
            entity.Property(e => e.Category)
                .HasMaxLength(30)
                .IsUnicode(false);
            entity.Property(e => e.DataType)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.Description).HasMaxLength(300);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.SettingKey).HasMaxLength(50);
            entity.Property(e => e.SettingValue).HasMaxLength(100);
            entity.Property(e => e.UpdatedDate).HasColumnType("datetime");

            entity.HasOne(d => d.Employee).WithMany(p => p.Settings)
                .HasForeignKey(d => d.EmployeeId)
                .HasConstraintName("FK_Settings_Employee");
        });

        modelBuilder.Entity<SlaPolicy>(entity =>
        {
            entity.HasKey(e => e.Priority).HasName("PK__SLA_POLI__534DF97A5C61ACCE");

            entity.ToTable("SLA_POLICY");
        });

        modelBuilder.Entity<VwCareAlert>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CareAlerts");

            entity.Property(e => e.AlertType).HasMaxLength(15);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.RefId).HasColumnName("RefID");
            entity.Property(e => e.RefTable).HasMaxLength(8);
        });

        modelBuilder.Entity<VwCareSchedule>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CareSchedule");

            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.CareType).HasMaxLength(80);
            entity.Property(e => e.Content).HasMaxLength(1000);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FullName).HasMaxLength(100);
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.ScheduleStatus).HasMaxLength(8);
        });

        modelBuilder.Entity<VwConversationInbox>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_ConversationInbox");

            entity.Property(e => e.AssignedEmployeeId).HasColumnName("AssignedEmployeeID");
            entity.Property(e => e.AssignedName).HasMaxLength(100);
            entity.Property(e => e.ClosedTime).HasPrecision(0);
            entity.Property(e => e.ConversationId).HasColumnName("ConversationID");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.FirstResponseTime).HasPrecision(0);
            entity.Property(e => e.LastCustomerMessageTime).HasPrecision(0);
            entity.Property(e => e.LastMessagePreview).HasMaxLength(80);
            entity.Property(e => e.LastMessageTime).HasPrecision(0);
            entity.Property(e => e.LastSenderType).HasMaxLength(10);
            entity.Property(e => e.OpenedTime).HasPrecision(0);
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
            entity.Property(e => e.OwnerName).HasMaxLength(100);
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.Status).HasMaxLength(10);
        });

        modelBuilder.Entity<VwCustomerAccountList>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CustomerAccountList");

            entity.Property(e => e.ApprovedByEmployeeId).HasColumnName("ApprovedByEmployeeID");
            entity.Property(e => e.ApprovedByName).HasMaxLength(100);
            entity.Property(e => e.ApprovedDate).HasColumnType("datetime");
            entity.Property(e => e.CreatedDate).HasColumnType("datetime");
            entity.Property(e => e.CustomerAccountId).HasColumnName("CustomerAccountID");
            entity.Property(e => e.CustomerEmail).HasMaxLength(100);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.CustomerPhone).HasMaxLength(15);
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.LastLoginTime).HasColumnType("datetime");
            entity.Property(e => e.RejectReason).HasMaxLength(300);
            entity.Property(e => e.Status).HasMaxLength(8);
            entity.Property(e => e.Username).HasMaxLength(50);
        });

        modelBuilder.Entity<VwCustomerHealth>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CustomerHealth");

            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.HealthStatus).HasMaxLength(6);
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
        });

        modelBuilder.Entity<VwCustomerHealthTrend>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CustomerHealthTrend");

            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.HealthStatus).HasMaxLength(6);
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
        });

        modelBuilder.Entity<VwCustomerOverview>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_CustomerOverview");

            entity.Property(e => e.Address).HasMaxLength(255);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.Gender).HasMaxLength(10);
            entity.Property(e => e.LastContactTime).HasColumnType("datetime");
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
            entity.Property(e => e.OwnerName).HasMaxLength(100);
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.Source).HasMaxLength(50);
        });

        modelBuilder.Entity<VwEffectiveSetting>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_EffectiveSettings");

            entity.Property(e => e.Category)
                .HasMaxLength(30)
                .IsUnicode(false);
            entity.Property(e => e.DataType)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.DepartmentId).HasColumnName("DepartmentID");
            entity.Property(e => e.Description).HasMaxLength(300);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FullName).HasMaxLength(100);
            entity.Property(e => e.SettingKey).HasMaxLength(50);
            entity.Property(e => e.SettingValue).HasMaxLength(100);
            entity.Property(e => e.UpdatedDate).HasColumnType("datetime");
        });

        modelBuilder.Entity<VwFeedbackSla>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_FeedbackSla");

            entity.Property(e => e.CreatedTime).HasColumnType("datetime");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.FeedbackStatus).HasMaxLength(50);
            entity.Property(e => e.FirstResponseDueTime).HasPrecision(0);
            entity.Property(e => e.FirstResponseTime).HasColumnType("datetime");
            entity.Property(e => e.FullName).HasMaxLength(100);
        });

        modelBuilder.Entity<VwInteractionHistory>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_InteractionHistory");

            entity.Property(e => e.Category).HasMaxLength(8);
            entity.Property(e => e.Content).HasMaxLength(2000);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.FullName).HasMaxLength(100);
            entity.Property(e => e.LogTime).HasColumnType("datetime");
            entity.Property(e => e.Result).HasMaxLength(200);
            entity.Property(e => e.SubType).HasMaxLength(80);
        });

        modelBuilder.Entity<VwMyCareTask>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_MyCareTasks");

            entity.Property(e => e.AssignedEmployeeId).HasColumnName("AssignedEmployeeID");
            entity.Property(e => e.AssignedName).HasMaxLength(100);
            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.CareType).HasMaxLength(80);
            entity.Property(e => e.Content).HasMaxLength(1000);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.Phone).HasMaxLength(15);
            entity.Property(e => e.RuleId).HasColumnName("RuleID");
            entity.Property(e => e.RuleName).HasMaxLength(100);
            entity.Property(e => e.ScheduleStatus).HasMaxLength(8);
        });

        modelBuilder.Entity<VwNeglectedCustomer>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_NeglectedCustomers");

            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.OwnerEmployeeId).HasColumnName("OwnerEmployeeID");
            entity.Property(e => e.OwnerName).HasMaxLength(100);
            entity.Property(e => e.Phone).HasMaxLength(15);
        });

        modelBuilder.Entity<VwOpenFeedback>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_OpenFeedback");

            entity.Property(e => e.CauseCategory).HasMaxLength(30);
            entity.Property(e => e.Content).HasMaxLength(2000);
            entity.Property(e => e.CreatedTime).HasColumnType("datetime");
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.EscalatedTime).HasColumnType("datetime");
            entity.Property(e => e.FeedbackId).HasColumnName("FeedbackID");
            entity.Property(e => e.FeedbackStatus).HasMaxLength(50);
            entity.Property(e => e.FeedbackType).HasMaxLength(50);
            entity.Property(e => e.FullName).HasMaxLength(100);
            entity.Property(e => e.PriorityName).HasMaxLength(6);
            entity.Property(e => e.Resolution).HasMaxLength(1000);
        });

        modelBuilder.Entity<VwPendingSurvey>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_PendingSurvey");

            entity.Property(e => e.CareId).HasColumnName("CareID");
            entity.Property(e => e.CareType).HasMaxLength(80);
            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.CustomerName).HasMaxLength(100);
            entity.Property(e => e.Email).HasMaxLength(100);
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.EmployeeName).HasMaxLength(100);
        });

        modelBuilder.Entity<VwSatisfactionScore>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_SatisfactionScores");

            entity.Property(e => e.CustomerId).HasColumnName("CustomerID");
            entity.Property(e => e.EmployeeId).HasColumnName("EmployeeID");
            entity.Property(e => e.Source).HasMaxLength(6);
        });

        modelBuilder.Entity<VwSystemSetting>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_SystemSettings");

            entity.Property(e => e.Category)
                .HasMaxLength(30)
                .IsUnicode(false);
            entity.Property(e => e.DataType)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.Description).HasMaxLength(300);
            entity.Property(e => e.SettingKey).HasMaxLength(50);
            entity.Property(e => e.SettingValue).HasMaxLength(100);
            entity.Property(e => e.UpdatedDate).HasColumnType("datetime");
        });

        modelBuilder.Entity<Ward>(entity =>
        {
            entity.HasKey(e => e.WardCode).HasName("PK__WARD__1A7FBFF1D2FF46B9");

            entity.ToTable("WARD");

            entity.HasIndex(e => e.ProvinceCode, "IX_Ward_Province");

            entity.Property(e => e.WardCode).ValueGeneratedNever();
            entity.Property(e => e.DivisionType).HasMaxLength(50);
            entity.Property(e => e.WardName).HasMaxLength(100);

            entity.HasOne(d => d.ProvinceCodeNavigation).WithMany(p => p.Wards)
                .HasForeignKey(d => d.ProvinceCode)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Ward_Province");
        });

        modelBuilder.Entity<WorkingHour>(entity =>
        {
            entity.HasKey(e => e.DayOfWeek).HasName("PK__WORKING___00D400DC2865E1CD");

            entity.ToTable("WORKING_HOUR");

            entity.Property(e => e.EndTime).HasPrecision(0);
            entity.Property(e => e.StartTime).HasPrecision(0);
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}

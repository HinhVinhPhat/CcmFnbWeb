using CcmFnb.Models.Entities;
using Microsoft.EntityFrameworkCore;

namespace CcmFnb.Models.EF;

/// <summary>
/// Everything the scaffold would overwrite on its next run lives here instead of in
/// <c>ApplicationDbContext.cs</c> (see the ccm-mvc-architecture skill).
/// </summary>
public partial class ApplicationDbContext
{
    /// <summary>
    /// Connection of the project database exactly as it looks in SQL Server Management Studio:
    /// instance <c>localhost\SQLEXPRESS</c>, Windows Authentication, database <c>CcmFnbDB</c>
    /// (created by <c>database/01</c>-<c>04</c>). The running application reaches the same database
    /// through <c>ConnectionStrings:DefaultConnection</c> (User Secrets) signing in as
    /// <c>app_ccm</c>; this constant is only used when the context is built without options
    /// (a scratch console, a script, a design-time tool).
    /// </summary>
    public const string FallbackConnectionString =
        @"Server=localhost\SQLEXPRESS;Database=CcmFnbDB;Trusted_Connection=True;TrustServerCertificate=True";

    /// <summary>Parameterless constructor for <see cref="OnConfiguring"/>.</summary>
    public ApplicationDbContext()
    {
    }

    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder)
    {
        // Dependency injection already configured the provider for the web application.
        if (optionsBuilder.IsConfigured)
        {
            return;
        }

        optionsBuilder.UseSqlServer(FallbackConnectionString);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        // These tables have triggers. SQL Server rejects OUTPUT (without INTO) on such a table,
        // which is what EF sends by default, so it must be turned off or every SaveChanges fails
        // with error 334.
        modelBuilder.Entity<Customer>().ToTable(tb => tb.UseSqlOutputClause(false));
        modelBuilder.Entity<Feedback>().ToTable(tb => tb.UseSqlOutputClause(false));
        modelBuilder.Entity<Employee>().ToTable(tb => tb.UseSqlOutputClause(false));
        modelBuilder.Entity<Account>().ToTable(tb => tb.UseSqlOutputClause(false));

        // Validation trigger on CARE (satisfaction score only for survey types).
        modelBuilder.Entity<Care>().ToTable(tb => tb.UseSqlOutputClause(false));

        // trg_Message_Validate on MESSAGE (closed conversation, foreign customer).
        modelBuilder.Entity<Message>().ToTable(tb => tb.UseSqlOutputClause(false));

        // Validation trigger on CONTACT and the low-score trigger on CUSTOMER_SURVEY.
        modelBuilder.Entity<Contact>().ToTable(tb => tb.UseSqlOutputClause(false));
        modelBuilder.Entity<CustomerSurvey>().ToTable(tb => tb.UseSqlOutputClause(false));

        // The portal account audit trigger means CUSTOMER_ACCOUNT may not be written with OUTPUT.
        modelBuilder.Entity<CustomerAccount>().ToTable(tb => tb.UseSqlOutputClause(false));
    }
}

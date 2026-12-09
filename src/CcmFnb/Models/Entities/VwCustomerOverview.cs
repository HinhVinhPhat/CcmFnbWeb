using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class VwCustomerOverview
{
    public int CustomerId { get; set; }

    public string CustomerName { get; set; } = null!;

    public string? Email { get; set; }

    public string? Phone { get; set; }

    public string? Gender { get; set; }

    public DateOnly? DateOfBirth { get; set; }

    public string? Address { get; set; }

    public int? ProvinceCode { get; set; }

    public int? WardCode { get; set; }

    public string? Source { get; set; }

    public DateOnly CreatedDate { get; set; }

    public int? OwnerEmployeeId { get; set; }

    public string? OwnerName { get; set; }

    public bool IsActive { get; set; }

    public int? ContactCount { get; set; }

    public int? CareCount { get; set; }

    public int? FeedbackCount { get; set; }

    public int? OpenFeedbackCount { get; set; }

    public DateTime? LastContactTime { get; set; }

    public DateOnly? LastCareDate { get; set; }
}

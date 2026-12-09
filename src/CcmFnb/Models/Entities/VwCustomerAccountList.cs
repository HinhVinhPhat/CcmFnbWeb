using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class VwCustomerAccountList
{
    public int CustomerAccountId { get; set; }

    public int CustomerId { get; set; }

    public string CustomerName { get; set; } = null!;

    public string? CustomerEmail { get; set; }

    public string? CustomerPhone { get; set; }

    public string Username { get; set; } = null!;

    public string Email { get; set; } = null!;

    public bool IsApproved { get; set; }

    public bool IsActive { get; set; }

    public DateTime CreatedDate { get; set; }

    public int? ApprovedByEmployeeId { get; set; }

    public string? ApprovedByName { get; set; }

    public DateTime? ApprovedDate { get; set; }

    public string? RejectReason { get; set; }

    public DateTime? LastLoginTime { get; set; }

    public string Status { get; set; } = null!;

    public int StatusSort { get; set; }
}

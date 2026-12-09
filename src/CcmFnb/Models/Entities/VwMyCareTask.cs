using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class VwMyCareTask
{
    public int CareId { get; set; }

    public int CustomerId { get; set; }

    public string CustomerName { get; set; } = null!;

    public string? Phone { get; set; }

    public int? AssignedEmployeeId { get; set; }

    public string AssignedName { get; set; } = null!;

    public string CareType { get; set; } = null!;

    public string? Content { get; set; }

    public DateOnly? ScheduledDate { get; set; }

    public int? DaysUntilDue { get; set; }

    public string ScheduleStatus { get; set; } = null!;

    public int? FeedbackId { get; set; }

    public int? RuleId { get; set; }

    public string? RuleName { get; set; }
}

using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class VwCustomerHealth
{
    public int CustomerId { get; set; }

    public string CustomerName { get; set; } = null!;

    public int? OwnerEmployeeId { get; set; }

    public int RecencyPart { get; set; }

    public int? SatisfactionPart { get; set; }

    public int? FeedbackPart { get; set; }

    public int? HealthScore { get; set; }

    public string HealthStatus { get; set; } = null!;
}

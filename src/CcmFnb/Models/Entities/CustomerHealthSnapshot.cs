using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class CustomerHealthSnapshot
{
    public int SnapshotId { get; set; }

    public int CustomerId { get; set; }

    public DateOnly SnapshotDate { get; set; }

    public int HealthScore { get; set; }

    public string HealthStatus { get; set; } = null!;

    public int RecencyPart { get; set; }

    public int SatisfactionPart { get; set; }

    public int FeedbackPart { get; set; }

    public DateTime CreatedTime { get; set; }

    public virtual Customer Customer { get; set; } = null!;
}

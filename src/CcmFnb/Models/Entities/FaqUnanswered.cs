using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class FaqUnanswered
{
    public int UnansweredId { get; set; }

    public string Question { get; set; } = null!;

    public DateTime AskedTime { get; set; }

    public int? CustomerAccountId { get; set; }

    public bool IsResolved { get; set; }

    public DateTime? ResolvedTime { get; set; }

    public string? Note { get; set; }

    public virtual CustomerAccount? CustomerAccount { get; set; }
}

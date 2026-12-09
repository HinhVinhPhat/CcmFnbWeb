using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class CareRule
{
    public int RuleId { get; set; }

    public string RuleName { get; set; } = null!;

    public string CareType { get; set; } = null!;

    public string TriggerEvent { get; set; } = null!;

    public int OffsetDays { get; set; }

    public bool IsActive { get; set; }

    public virtual CareType CareTypeNavigation { get; set; } = null!;

    public virtual ICollection<Care> Cares { get; set; } = new List<Care>();
}

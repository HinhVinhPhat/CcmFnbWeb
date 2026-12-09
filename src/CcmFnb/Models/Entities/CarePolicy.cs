using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class CarePolicy
{
    public byte PolicyId { get; set; }

    public int MaxDaysWithoutCare { get; set; }
}

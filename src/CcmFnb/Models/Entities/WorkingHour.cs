using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class WorkingHour
{
    public byte DayOfWeek { get; set; }

    public bool IsWorking { get; set; }

    public TimeOnly? StartTime { get; set; }

    public TimeOnly? EndTime { get; set; }
}

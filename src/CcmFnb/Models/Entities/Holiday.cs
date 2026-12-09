using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class Holiday
{
    public DateOnly HolidayDate { get; set; }

    public string HolidayName { get; set; } = null!;
}

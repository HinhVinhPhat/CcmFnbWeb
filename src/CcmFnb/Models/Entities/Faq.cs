using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class Faq
{
    public int FaqId { get; set; }

    public string Question { get; set; } = null!;

    public string Answer { get; set; } = null!;

    public string? Keywords { get; set; }

    public string? Topic { get; set; }

    public bool IsActive { get; set; }

    public int SortOrder { get; set; }

    public int ViewCount { get; set; }
}

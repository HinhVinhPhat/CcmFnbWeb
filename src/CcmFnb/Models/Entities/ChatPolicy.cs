using System;
using System.Collections.Generic;

namespace CcmFnb.Models.Entities;

public partial class ChatPolicy
{
    public byte PolicyId { get; set; }

    public int FirstResponseHours { get; set; }

    public int EscalateHours { get; set; }
}

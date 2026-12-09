namespace CcmFnb.Helpers;

/// <summary>
/// The colour a badge carries for a coded database value (design.md 2.2). The text always comes from
/// the resource files through <c>L.Label(group, code)</c>; this class only decides the colour, and a
/// status is never shown by colour alone.
/// </summary>
public static class Badges
{
    /// <summary>Feedback priority: 1 High, 2 Medium, 3 Low.</summary>
    public static string ForPriority(byte priority) => priority switch
    {
        1 => "b-danger",
        2 => "b-warning",
        _ => "b-neutral"
    };

    /// <summary>Feedback status, from <c>CHK_Feedback_Status</c>.</summary>
    public static string ForFeedbackStatus(string? status) => status switch
    {
        WorkConstants.FeedbackStatuses.New => "b-info",
        WorkConstants.FeedbackStatuses.InProgress => "b-warning",
        WorkConstants.FeedbackStatuses.Resolved => "b-success",
        WorkConstants.FeedbackStatuses.Closed => "b-neutral",
        _ => "b-neutral"
    };

    /// <summary>Care schedule: Overdue, Today, Upcoming (<c>vw_CareSchedule</c>).</summary>
    public static string ForScheduleStatus(string? status) => status switch
    {
        WorkConstants.ScheduleStatus.Overdue => "b-danger",
        WorkConstants.ScheduleStatus.Today => "b-warning",
        WorkConstants.ScheduleStatus.Upcoming => "b-info",
        _ => "b-neutral"
    };

    /// <summary>The soft-delete state of a customer: still cared for, or put aside.</summary>
    public static string ForActive(bool isActive) => isActive ? "b-success" : "b-neutral";

    /// <summary>An account that can sign in, or one a Manager has locked.</summary>
    public static string ForAccountState(bool isActive) => isActive ? "b-success" : "b-danger";

    /// <summary>A portal account state, from <c>vw_CustomerAccountList.Status</c> (M19).</summary>
    public static string ForCustomerAccountStatus(string? status) => status switch
    {
        WorkConstants.CustomerAccountState.Approved => "b-success",
        WorkConstants.CustomerAccountState.Rejected => "b-danger",
        WorkConstants.CustomerAccountState.Locked => "b-neutral",
        _ => "b-warning"
    };

    /// <summary>The action of an <c>AUDIT_LOG</c> row. A delete and a status change stand out.</summary>
    public static string ForAuditAction(string? action) => action switch
    {
        "Insert" => "b-info",
        "Update" => "b-neutral",
        "Assign" => "b-warning",
        "StatusChange" => "b-warning",
        "Delete" => "b-danger",
        "Approve" => "b-success",
        "Reject" => "b-danger",
        "Lock" => "b-neutral",
        "Unlock" => "b-info",
        _ => "b-neutral"
    };

    /// <summary>Care task status: Planned, Done, Cancelled.</summary>
    public static string ForCareStatus(string? status) => status switch
    {
        WorkConstants.CareStatus.Planned => "b-info",
        WorkConstants.CareStatus.Done => "b-success",
        WorkConstants.CareStatus.Cancelled => "b-danger",
        _ => "b-neutral"
    };

    /// <summary>Customer health band from vw_CustomerHealth.</summary>
    public static string ForHealth(string? status) => status switch
    {
        WorkConstants.CustomerHealth.Good => "b-success",
        WorkConstants.CustomerHealth.Watch => "b-warning",
        WorkConstants.CustomerHealth.AtRisk => "b-danger",
        _ => "b-neutral"
    };
}

using CcmFnb.Helpers;

namespace CcmFnb.Tests;

/// <summary>
/// Pure helpers, no database: the legacy demo hash, the SQL error translation keys and the
/// password length rule. The integration tests that need SQL Server arrive with M07.
/// </summary>
public class UtilsTests
{
    [Fact]
    public void LegacyHash_MatchesTheValueStoredBySqlServer()
    {
        // The sample data stores HASHBYTES('SHA2_256', N'123456') as hex; SQL Server hashes the
        // nvarchar string, i.e. UTF-16 little-endian, not UTF-8.
        Assert.Equal(
            "EC278A38901287B2771A13739520384D43E4B078F78AFFE702DEF108774CCE24",
            Utils.ComputeLegacySha256("123456"));
    }

    [Fact]
    public void LegacyHash_IsVerifiedCaseInsensitively()
    {
        var stored = Utils.ComputeLegacySha256("123456").ToLowerInvariant();

        Assert.True(Utils.VerifyLegacySha256("123456", stored));
        Assert.False(Utils.VerifyLegacySha256("1234567", stored));
    }

    [Theory]
    [InlineData("not-a-hash")]
    [InlineData("")]
    [InlineData(null)]
    public void LegacyHash_RecognisesOnly64HexCharacters(string? value) =>
        Assert.False(Utils.IsLegacySha256Hash(value));

    [Fact]
    public void LegacyHash_AcceptsAny64HexCharacters() =>
        // The UTF-8 hash of 123456 has the same shape; only the comparison decides, and a
        // PasswordHasher hash never looks like this.
        Assert.True(Utils.IsLegacySha256Hash(
            "8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92"));

    [Fact]
    public void SqlProcedureCodes_MapToResourceKeys()
    {
        Assert.Equal("Error_FeedbackNeedsAssignee", Utils.ProcedureErrorKey(50004));
        Assert.Equal("Error_CustomerNotActive", Utils.ProcedureErrorKey(50006));
        Assert.Equal("Error_Unexpected", Utils.ProcedureErrorKey(99999));
    }

    [Fact]
    public void CareCodes_MapToResourceKeys()
    {
        Assert.Equal("Error_CareTaskNotFound", Utils.CareErrorKey(50032));
        Assert.Equal("Error_ResolutionOrCauseInvalid", Utils.CareErrorKey(50035));
    }

    [Fact]
    public void ChatCodes_MapToResourceKeys() =>
        Assert.Equal("Error_ChatConversationClosed", Utils.ChatErrorKey(50051));

    [Theory]
    [InlineData(50004, "Error_FeedbackNeedsAssignee")]
    [InlineData(50040, "Error_CareTypeInvalid")]
    [InlineData(50057, "Error_Unexpected")]
    [InlineData(12345, null)]
    public void TranslateSqlNumber_ReturnsNullForUnknownCodes(int number, string? expected) =>
        Assert.Equal(expected, Utils.TranslateSqlNumber(number, string.Empty));

    [Fact]
    public void ConstraintNames_MapToBusinessKeys()
    {
        Assert.Equal(
            "Error_FeedbackNeedsAssignee",
            Utils.TranslateConstraintErrorKey("The ALTER TABLE statement conflicted with the CHECK constraint \"CHK_Feedback_Assignee\"."));
        Assert.Equal(
            "Error_CustomerNeedsContact",
            Utils.TranslateConstraintErrorKey("conflicted with the CHECK constraint \"CHK_Customer_Contact\"."));
        Assert.Equal(
            "Error_RecordReferenced",
            Utils.TranslateConstraintErrorKey("conflicted with the REFERENCE constraint \"FK_Care_Customer\"."));
    }

    [Fact]
    public void DuplicateIndexes_MapToBusinessKeys()
    {
        Assert.Equal(
            "Error_CustomerEmailTaken",
            Utils.TranslateDuplicateErrorKey("Cannot insert duplicate key row ... index 'UX_Customer_Email'."));
        Assert.Equal(
            "Error_DuplicateData",
            Utils.TranslateDuplicateErrorKey("Cannot insert duplicate key row ... index 'IX_Other'."));
    }

    [Theory]
    [InlineData("12345678", true)]
    [InlineData("1234567", false)]
    [InlineData(null, false)]
    public void PasswordLength_NeedsEightCharacters(string? password, bool expected) =>
        Assert.Equal(expected, PasswordRules.IsAcceptable(password));

    [Theory]
    [InlineData(0, 1)]
    [InlineData(-5, 1)]
    [InlineData(3, 3)]
    public void PageNumber_IsClampedToTheFirstPage(int input, int expected) =>
        Assert.Equal(expected, Utils.SanitisePage(input));

    [Theory]
    [InlineData(null, 20)]
    [InlineData(0, 20)]
    [InlineData(1000, 20)]
    [InlineData(50, 50)]
    public void PageSize_StaysInTheAcceptedRange(int? input, int expected) =>
        Assert.Equal(expected, Utils.SanitisePageSize(input));
}

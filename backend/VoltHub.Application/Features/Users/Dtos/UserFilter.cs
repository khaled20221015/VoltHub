namespace VoltHub.Application.Features.Users.Dtos;

using VoltHub.Application.Common.Models;

public class UserFilter : PagedRequest
{
    public int? RoleId { get; set; }

    public DateTime? CreatedFrom { get; set; }
    public DateTime? CreatedTo { get; set; }
}

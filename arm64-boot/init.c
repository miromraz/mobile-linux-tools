#include <fcntl.h>
#include <linux/magic.h>
#include <stdio.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/statfs.h>
#include <sys/sysmacros.h>
#include <sys/utsname.h>
#include <unistd.h>

int main(void)
{
	struct utsname uts;
	struct statfs fs;
	int fd;

	if (getpid() != 1 || uname(&uts) || statfs("/", &fs) ||
	    fs.f_type != EXT4_SUPER_MAGIC || access("/test-root-only", F_OK))
		return 1;

	/* A ramdisk may already have moved devtmpfs onto the new root. */
	mount("devtmpfs", "/dev", "devtmpfs", 0, NULL);
	mknod("/dev/console", S_IFCHR | 0600, makedev(5, 1));
	fd = open("/dev/console", O_WRONLY);
	if (fd < 0)
		return 2;
	dprintf(fd, "VERIFIED EXT4 PID1: %s %s\n", uts.release, uts.machine);
	reboot(RB_POWER_OFF);
	return 3;
}

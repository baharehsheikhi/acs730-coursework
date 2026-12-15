# Monitoring

The EC2 StatusCheckFailed metric would have helped determine whether the broken deployment was caused by an underlying infrastructure failure, although it cannot directly detect Kubernetes Pod readiness failures.
I selected a threshold of one failed status check for two consecutive 60-second periods to detect persistent infrastructure failures while reducing transient alerts.

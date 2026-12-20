INstall-module Az.Resources

install-module Az.recoveryservices

 

Connect-AzAccount

Select-AzSubscription -SubscriptionId "<vault-subscription-id>"

 

Get-AzResourceProvider -ProviderNamespace "Microsoft.RecoveryServices"

 

$TargetServerName='XXXXXXXX'

$vault = Get-AzRecoveryServicesVault -ResourceGroupName "XXXXXX" -Name "XXXXXXX"

$RetentionDays = 60

$container = Get-AzRecoveryServicesBackupContainer -ContainerType AzureVMAppContainer -BackupManagementType AzureWorkload -FriendlyName "XXXXXXX" -VaultId $vault.ID

$unhealthySqlDatabases = Get-AzRecoveryServicesBackupItem `

    -BackupManagementType AzureWorkload `

    -WorkloadType MSSQL `

    -VaultId $vault.ID | Where-Object {

        $_.ServerName -like "$TargetServerName" -and

        $_.ProtectionStatus -ne "Healthy"

    }

 

# 5. Display results

if ($unhealthySqlDatabases) {

    $expiryDate = (Get-Date).AddDays($RetentionDays).ToUniversalTime()

 

    foreach ($db in $unhealthySqlDatabases) {

        Write-Host "Triggering backup for: $($db.FriendlyName)..." -ForegroundColor Cyan

 

        $job = Backup-AzRecoveryServicesBackupItem `

            -Item $db `

            -BackupType Full `

            -EnableCompression `

            -ExpiryDateTimeUTC $expiryDate `

            -VaultId $vault.ID

 

        Write-Host "Backup job started! Job ID: $($job.JobId) | Status: $($job.Status)" -ForegroundColor Green

    }

} else {

    Write-Host "No unhealthy SQL databases found on $TargetServerName." -ForegroundColor Green

}
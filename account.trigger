trigger AccountTrigger on Account (before insert, before update, after insert, after update) {
    
    if(Trigger.isBefore && Trigger.isInsert) {
        for(Account acc : Trigger.new) {
            // Validate account
            if(acc.Name == null || acc.Name == '') {
                acc.addError('Name is required');
            }
            
            // Set default values
            if(acc.Type == null) {
                acc.Type = 'Prospect';
            }
            
            // Calculate credit limit
            if(acc.AnnualRevenue != null && acc.AnnualRevenue > 1000000) {
                acc.Credit_Limit__c = acc.AnnualRevenue * 0.1;
            }
        }
    }
    
    if(Trigger.isBefore && Trigger.isUpdate) {
        for(Account acc : Trigger.new) {
            Account oldAcc = Trigger.oldMap.get(acc.Id);
            
            // Validate account
            if(acc.Name == null || acc.Name == '') {
                acc.addError('Name is required');
            }
            
            // Recalculate credit limit if revenue changed
            if(acc.AnnualRevenue != oldAcc.AnnualRevenue) {
                if(acc.AnnualRevenue != null && acc.AnnualRevenue > 1000000) {
                    acc.Credit_Limit__c = acc.AnnualRevenue * 0.1;
                }
            }
        }
    }
    
    if(Trigger.isAfter && Trigger.isInsert) {
        
        for(Account acc : Trigger.new) {
            // Create default contact for enterprise accounts
            if(acc.Type == 'Customer' && acc.AnnualRevenue > 5000000) {
                Contact con = new Contact();
                con.AccountId = acc.Id;
                con.LastName = 'Primary Contact';
                con.Email = 'contact@' + acc.Name.toLowerCase().replace(' ', '') + '.com';
                insert con;
            }
            
            // Create welcome opportunity
            if(acc.Type == 'Customer') {
                Opportunity opp = new Opportunity();
                opp.AccountId = acc.Id;
                opp.Name = acc.Name + ' - Welcome';
                opp.StageName = 'Prospecting';
                opp.CloseDate = Date.today().addDays(30);
                insert opp;
            }
        }
    }
    
    if(Trigger.isAfter && Trigger.isUpdate) {
        Set<Id> accountIds = new Set<Id>();
        
        for(Account acc : Trigger.new) {
            Account oldAcc = Trigger.oldMap.get(acc.Id);
            
            // If status changed to Customer, create opportunity
            if(acc.Type == 'Customer' && oldAcc.Type != 'Customer') {
                accountIds.add(acc.Id);
            }
        }
        
        if(!accountIds.isEmpty()) {
            for(Id accId : accountIds) {
                Account acc = Trigger.newMap.get(accId);
                Opportunity opp = new Opportunity();
                opp.AccountId = accId;
                opp.Name = acc.Name + ' - Upgrade';
                opp.StageName = 'Prospecting';
                opp.CloseDate = Date.today().addDays(30);
                insert opp;
            }
        }
    }
}
trigger AccountTrigger on Account (before insert,after insert) {
    //Before Insert

    for(Account acc : Trigger.New){
        if(acc.Industry==null) acc.Industry='banking';
	}
    //after insert
    if(trigger.isInsert && trigger.isAfter){
        List<Contact> contactList = new List<Contact>(); 
        for(Account acc : trigger.new){
            	contact con = new contact();
            	con.LastName = acc.name+' contactApexTrigger';
            	con.AccountId = acc.Id;
            	contactList.add(con);
            	Insert contactList;
        	}
		}
    
  }
public class AccountTriggerHandler {
    public static void beforeinsert(List<Account> AccList){
        for(Account acc : AccList){
            if(acc.Industry==NULL) acc.Industry = 'Banking';
		}
	}
}
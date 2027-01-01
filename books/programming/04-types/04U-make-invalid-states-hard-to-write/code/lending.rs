use std::marker::PhantomData;

pub struct Available { id: u32 }
pub struct Fresh;
pub struct Renewed;
pub struct Loan<S> { id: u32, due: u32, last: u32, state: PhantomData<S> }

#[derive(Debug, PartialEq)]
pub enum Error { BeforeActivity, Overdue, CalendarOverflow }
#[derive(Debug, PartialEq)]
pub struct Receipt { pub id: u32, pub days_late: u32 }

impl Available {
    pub fn new(id: u32) -> Self { Self { id } }
    pub fn checkout(self, day: u32) -> Result<Loan<Fresh>, (Self, Error)> {
        match day.checked_add(14) {
            Some(due) => Ok(Loan { id: self.id, due, last: day, state: PhantomData }),
            None => Err((self, Error::CalendarOverflow)),
        }
    }
}

impl Loan<Fresh> {
    pub fn renew(self, day: u32) -> Result<Loan<Renewed>, (Self, Error)> {
        if day < self.last { return Err((self, Error::BeforeActivity)); }
        if day > self.due { return Err((self, Error::Overdue)); }
        match self.due.checked_add(7) {
            Some(due) => Ok(Loan { id: self.id, due, last: day, state: PhantomData }),
            None => Err((self, Error::CalendarOverflow)),
        }
    }
}

impl<S> Loan<S> {
    pub fn due(&self) -> u32 { self.due }
    pub fn give_back(self, day: u32) -> Result<(Available, Receipt), (Self, Error)> {
        if day < self.last { return Err((self, Error::BeforeActivity)); }
        let receipt = Receipt { id: self.id, days_late: day.saturating_sub(self.due) };
        Ok((Available { id: self.id }, receipt))
    }
}

